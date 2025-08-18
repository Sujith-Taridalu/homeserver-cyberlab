#!/usr/bin/env bash
# Shared configuration and input validation for the Splunk alert-action
# response scripts (block_ip_firewall.sh, disable_ad_user.sh,
# disable_computer_account.sh). Sourced, not executed.
#
# Security model (see Splunk-Response-Actions.md):
#   * Alert data is never trusted: every value must match a strict allowlist
#     pattern before it is placed in a PowerShell command, and protected
#     objects (DC, Splunk server, built-in/admin accounts) are refused.
#   * SSH host keys are verified against a pinned known_hosts file.
#   * The remote account is a dedicated, delegated service account, not a
#     Domain Admin / built-in Administrator.

# ---- Configuration (override via environment) -------------------------------
SOAR_KEY="${SOAR_KEY:-/opt/splunk/etc/ssh/splunk_auto}"
SOAR_KNOWN_HOSTS="${SOAR_KNOWN_HOSTS:-/opt/splunk/etc/ssh/known_hosts}"
SOAR_USER="${SOAR_USER:-svc-splunk-soar}"

# Domain controller used for the AD account actions.
SOAR_DC_HOST="${SOAR_DC_HOST:-10.10.10.251}"
# Host that enforces IP blocks. Creating Windows Firewall rules needs local
# admin rights on that host; on a DC that is equivalent to domain-wide admin,
# so the default enforcement point is the domain-joined Windows 10 endpoint.
SOAR_FW_HOST="${SOAR_FW_HOST:-10.10.10.109}"

# Only objects inside these OUs may be disabled.
SOAR_USER_OU="${SOAR_USER_OU:-OU=LabUsers,DC=win-server,DC=local}"
SOAR_COMPUTER_OU="${SOAR_COMPUTER_OU:-OU=LabComputers,DC=win-server,DC=local}"

# Never act on these (space-separated, case-insensitive for names).
SOAR_PROTECTED_IPS="${SOAR_PROTECTED_IPS:-10.10.10.1 10.10.10.200 10.10.10.243 10.10.10.251}"
SOAR_PROTECTED_USERS="${SOAR_PROTECTED_USERS:-Administrator krbtgt Guest DefaultAccount WDAGUtilityAccount ${SOAR_USER}}"
SOAR_PROTECTED_COMPUTERS="${SOAR_PROTECTED_COMPUTERS:-AD-DC1}"

# SOAR_DRY_RUN=1 prints the remote PowerShell instead of executing it.
SOAR_DRY_RUN="${SOAR_DRY_RUN:-0}"

# ---- Helpers ----------------------------------------------------------------
soar_die() { echo "ERROR ${SOAR_ACTION:-soar}: $1" >&2; exit "${2:-1}"; }

# Splunk scripted alerts expose the results file as SPLUNK_ARG_8 / $8 (usually
# gzip-compressed). A single argument is accepted for manual testing.
soar_results_file() {
  local f="${SPLUNK_ARG_8:-${8:-${1:-}}}"
  [[ -n "$f" && -f "$f" ]] || soar_die "results file not found" 2
  printf '%s' "$f"
}

# First data row, first column; tolerates gzip, CRLF, quotes and spaces.
soar_first_value() {
  gzip -cdf -- "$1" | awk -F, 'NR==2 {v=$1; gsub(/\r/,"",v); gsub(/^[ "]+|[ "]+$/,"",v); print v; exit}'
}

soar_in_list() {  # soar_in_list VALUE "LIST" -> case-insensitive membership
  local v item
  v=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  for item in $2; do
    [[ "$v" == "$(printf '%s' "$item" | tr '[:upper:]' '[:lower:]')" ]] && return 0
  done
  return 1
}

soar_validate_ipv4() {
  local ip="$1" o
  [[ "$ip" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || soar_die "not an IPv4 address" 3
  for o in "${BASH_REMATCH[@]:1}"; do
    (( 10#$o <= 255 )) || soar_die "IPv4 octet out of range" 3
  done
  case "$ip" in 0.*|127.*|255.255.255.255|22[4-9].*|23[0-9].*) soar_die "refusing special-purpose address $ip" 4 ;; esac
  soar_in_list "$ip" "$SOAR_PROTECTED_IPS" && soar_die "refusing protected address $ip" 4
  return 0
}

soar_validate_user() {  # sAMAccountName subset: letters, digits, . _ - (max 20)
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{0,19}$ ]] || soar_die "invalid account name" 3
  soar_in_list "$1" "$SOAR_PROTECTED_USERS" && soar_die "refusing protected account $1" 4
  return 0
}

soar_validate_computer() {  # NetBIOS name, optional trailing $ (max 15 + $)
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9-]{0,14}\$?$ ]] || soar_die "invalid computer name" 3
  soar_in_list "${1%\$}" "$SOAR_PROTECTED_COMPUTERS" && soar_die "refusing protected computer $1" 4
  return 0
}

soar_validate_dn() {  # config values only; no quotes or PowerShell metacharacters
  [[ "$1" =~ ^[A-Za-z0-9=,\ -]+$ ]] || soar_die "invalid OU distinguished name in config" 5
}

# Run a PowerShell script (read from stdin) on HOST over SSH with a pinned host key.
soar_run_ps() {
  local host="$1"
  if [[ "$SOAR_DRY_RUN" == "1" ]]; then
    echo "--- DRY RUN: ssh ${SOAR_USER}@${host} (StrictHostKeyChecking=yes)"; cat; return 0
  fi
  [[ -s "$SOAR_KNOWN_HOSTS" ]] || soar_die "pinned known_hosts file missing: $SOAR_KNOWN_HOSTS" 6
  ssh -i "$SOAR_KEY" \
      -o BatchMode=yes -o IdentitiesOnly=yes \
      -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$SOAR_KNOWN_HOSTS" \
      -o ConnectTimeout=15 \
      "${SOAR_USER}@${host}" \
      powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -
}

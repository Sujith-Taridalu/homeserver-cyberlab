#!/usr/bin/env bash
# Splunk alert action: block the IP in column 1 of the alert results, inbound
# and outbound, on the firewall enforcement host (SOAR_FW_HOST).
set -euo pipefail
SOAR_ACTION="block_ip_firewall"
# shellcheck source=soar_common.sh
source "$(dirname "$0")/soar_common.sh"

RESULTS=$(soar_results_file "$@")
ip=$(soar_first_value "$RESULTS")
[[ -n "$ip" ]] || soar_die "empty IP in results" 3
soar_validate_ipv4 "$ip"   # exits unless $ip is a plain, non-protected IPv4 address

# $ip contains only digits and dots at this point, so it is safe to embed.
soar_run_ps "$SOAR_FW_HOST" <<PS
\$ErrorActionPreference = 'Stop'
\$ip = '${ip}'
if (-not (Get-NetFirewallRule -DisplayName "SOAR_Block_In_\$ip" -ErrorAction SilentlyContinue)) { New-NetFirewallRule -DisplayName "SOAR_Block_In_\$ip" -Direction Inbound -RemoteAddress \$ip -Action Block -Profile Any | Out-Null }
if (-not (Get-NetFirewallRule -DisplayName "SOAR_Block_Out_\$ip" -ErrorAction SilentlyContinue)) { New-NetFirewallRule -DisplayName "SOAR_Block_Out_\$ip" -Direction Outbound -RemoteAddress \$ip -Action Block -Profile Any | Out-Null }
Write-Output ("OK BlockedIP:{0}" -f \$ip)
PS

#!/usr/bin/env bash
# Splunk alert action: disable the AD user in column 1 of the alert results.
# Only accounts inside SOAR_USER_OU that are not protected/admin accounts.
set -euo pipefail
SOAR_ACTION="disable_ad_user"
# shellcheck source=soar_common.sh
source "$(dirname "$0")/soar_common.sh"

RESULTS=$(soar_results_file "$@")
user=$(soar_first_value "$RESULTS")
[[ -n "$user" ]] || soar_die "empty username in results" 3
soar_validate_user "$user"        # letters, digits, . _ - only; not protected
soar_validate_dn "$SOAR_USER_OU"

soar_run_ps "$SOAR_DC_HOST" <<PS
\$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
\$name = '${user}'
\$u = Get-ADUser -Filter "SamAccountName -eq '\$name'" -SearchBase '${SOAR_USER_OU}' -SearchScope Subtree -Properties adminCount
if (-not \$u) { throw "User \$name not found inside ${SOAR_USER_OU}; refusing" }
if (\$u.adminCount -eq 1) { throw "User \$name is (or was) a privileged account; refusing" }
Disable-ADAccount -Identity \$u -Confirm:\$false
Write-Output ("OK Disabled:{0}" -f \$u.SamAccountName)
PS

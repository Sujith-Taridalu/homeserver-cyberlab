#!/usr/bin/env bash
# Splunk alert action: disable the AD computer account in column 1 of the alert
# results. Only computers inside SOAR_COMPUTER_OU; the DC is always refused.
set -euo pipefail
SOAR_ACTION="disable_computer_account"
# shellcheck source=soar_common.sh
source "$(dirname "$0")/soar_common.sh"

RESULTS=$(soar_results_file "$@")
comp=$(soar_first_value "$RESULTS")
[[ -n "$comp" ]] || soar_die "empty computer name in results" 3
soar_validate_computer "$comp"    # NetBIOS characters only; not protected
soar_validate_dn "$SOAR_COMPUTER_OU"
sam="${comp%\$}\$"                # normalise to the SAM name with trailing $

soar_run_ps "$SOAR_DC_HOST" <<PS
\$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
\$sam = '${sam}'
\$c = Get-ADComputer -Filter "SamAccountName -eq '\$sam'" -SearchBase '${SOAR_COMPUTER_OU}' -SearchScope Subtree
if (-not \$c) { throw "Computer \$sam not found inside ${SOAR_COMPUTER_OU}; refusing" }
Disable-ADAccount -Identity \$c -Confirm:\$false
Write-Output ("OK DisabledComputer:{0}" -f \$c.SamAccountName)
PS

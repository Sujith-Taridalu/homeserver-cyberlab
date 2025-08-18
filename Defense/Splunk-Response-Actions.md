# 🛡️ Splunk Response Actions (Alert Scripts)

Three Splunk alert-action scripts turn a triggered alert into a containment step:

| Script | Action | Runs on |
|---|---|---|
| `block_ip_firewall.sh` | Inbound + outbound Windows Firewall block for the alert's IP | `SOAR_FW_HOST` (Windows 10 endpoint) |
| `disable_ad_user.sh` | Disable the alert's AD user | `SOAR_DC_HOST` (domain controller) |
| `disable_computer_account.sh` | Disable the alert's AD computer account | `SOAR_DC_HOST` |

All three read the first column of the first result row from the alert's results
file (`SPLUNK_ARG_8`, gzip or plain CSV) and share `soar_common.sh` for
configuration and validation.

---

## 🔐 Security model

**1. Alert data is untrusted.** Values come from log data an attacker can
influence, so nothing is pasted into PowerShell until it passes a strict
allowlist:

| Input | Accepted pattern | Always refused |
|---|---|---|
| IP | plain IPv4, each octet 0–255 | loopback, 0.x, multicast, broadcast, the gateway, Proxmox host, Splunk server and DC |
| User | `^[A-Za-z0-9][A-Za-z0-9._-]{0,19}$` | Administrator, krbtgt, Guest, DefaultAccount, WDAGUtilityAccount, the service account itself; any account with `adminCount=1` |
| Computer | NetBIOS name, optional trailing `$` | the domain controller (`AD-DC1`) |

The AD scripts also look the object up with `-SearchBase` limited to the lab OUs
(`OU=LabUsers` / `OU=LabComputers`), so they cannot touch anything outside them.

**2. SSH host keys are pinned.** `StrictHostKeyChecking=yes` with a dedicated
`known_hosts` file; the scripts refuse to run if that file is missing, so a
spoofed DC/endpoint cannot receive the key.

**3. Least privilege, no Domain Admin.** The scripts connect as a dedicated
`svc-splunk-soar` account that can only:

- write `userAccountControl` (enable/disable) on users in `OU=LabUsers` and
  computers in `OU=LabComputers`; and
- manage Windows Firewall rules on the Windows 10 endpoint, where it is a local
  administrator of that one machine only.

Firewall blocks are deliberately **not** enforced on the DC: creating firewall
rules needs local admin rights, and local admin on a domain controller is
effectively domain-wide admin.

---

## ⚙️ One-time setup

Replace `<DOMAIN>` with the domain's NetBIOS name.

### 1. Service account and AD delegation (on the DC)

```powershell
New-ADUser -Name "svc-splunk-soar" -SamAccountName "svc-splunk-soar" `
  -Path "OU=LabUsers,DC=win-server,DC=local" `
  -AccountPassword (Read-Host -AsSecureString "Password") -Enabled $true

# Allow only enable/disable (userAccountControl) on objects in the lab OUs
dsacls "OU=LabUsers,DC=win-server,DC=local"     /I:S /G "<DOMAIN>\svc-splunk-soar:RPWP;userAccountControl;user"
dsacls "OU=LabComputers,DC=win-server,DC=local" /I:S /G "<DOMAIN>\svc-splunk-soar:RPWP;userAccountControl;computer"
```

Do **not** add the account to Domain Admins, Administrators, or Account Operators.

### 2. Firewall enforcement host (Windows 10 endpoint)

```powershell
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Start-Service sshd; Set-Service sshd -StartupType Automatic
Add-LocalGroupMember -Group "Administrators" -Member "<DOMAIN>\svc-splunk-soar"
```

### 3. SSH key and pinned host keys (on the Splunk server)

```bash
sudo -u splunk ssh-keygen -t ed25519 -N "" -f /opt/splunk/etc/ssh/splunk_auto
# Copy splunk_auto.pub into C:\Users\svc-splunk-soar\.ssh\authorized_keys on
# the DC and on the Windows 10 endpoint.

# Pin host keys, then compare the fingerprints with the ones shown on each
# Windows host:  ssh-keygen -lf C:\ProgramData\ssh\ssh_host_ed25519_key.pub
ssh-keyscan -t ed25519 10.10.10.251 10.10.10.109 | sudo -u splunk tee /opt/splunk/etc/ssh/known_hosts
ssh-keygen -lf /opt/splunk/etc/ssh/known_hosts
```

### 4. Install the scripts

Copy `soar_common.sh` and the three action scripts into
`$SPLUNK_HOME/bin/scripts/`, make the action scripts executable, and select
them under the alert's **Run a script** action.

Settings such as `SOAR_DC_HOST`, `SOAR_FW_HOST`, the OUs, and the protected lists
are defined at the top of `soar_common.sh` and can be overridden with
environment variables.

---

## 🧪 Testing without touching AD

`SOAR_DRY_RUN=1` validates the input and prints the PowerShell that would run,
without connecting:

```bash
printf 'user\njdoe\n' > /tmp/r.csv
SOAR_DRY_RUN=1 ./disable_ad_user.sh /tmp/r.csv        # prints the script
printf 'user\nAdministrator\n' > /tmp/r.csv
SOAR_DRY_RUN=1 ./disable_ad_user.sh /tmp/r.csv        # ERROR ... refusing protected account
```

Injection strings such as `jdoe'; Add-ADGroupMember 'Domain Admins' jdoe; '` and
`1.2.3.4$(whoami)` are rejected by validation before any command is built.

> **Status:** the hardened scripts were checked with dry runs (valid input,
> injection payloads, and protected targets). The live AD and firewall actions
> under the delegated account have not yet been re-tested in the lab.

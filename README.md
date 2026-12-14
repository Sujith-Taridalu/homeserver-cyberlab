# Sujith's Cybersecurity Home Lab

Welcome to my personal cybersecurity home lab — a virtualized environment built on bare-metal hardware using Proxmox VE. This lab is a long-term, evolving platform where I explore offensive and defensive security, simulate real-world attacks, test detection tools, and continuously sharpen my skills.

---

## 🔧 Lab Infrastructure

- **Host Platform:** Proxmox VE (Type 1 Hypervisor) running on Dell T3620
- **Network Topology:** Flat network with virtual bridge (`vmbr0`)
- **Primary Virtual Machines:**
  - 🔴 **Kali Linux** – attack & exploitation
  - 🎯 **Metasploitable2** – intentionally vulnerable target
  - 🔵 **Windows 10** – blue team/logging analysis
  - ⚙️ **Ubuntu Server** – hosts DVWA, web apps, and services
  - 🔐 **Windows Server 2022** – Domain Controller (Active Directory, DNS, GPOs)
  - 📊 **Ubuntu (Splunk Enterprise)** – SIEM receiving AD logs via the Splunk Universal Forwarder
  - 🍯 **Cowrie** – SSH honeypot

> IP addresses in the write-ups use the placeholder range `10.10.10.0/24`; host
> numbers (the last octet) match the screenshots.

---

## 🧠 Purpose of the Lab

- Explore cybersecurity beyond certification paths
- Simulate end-to-end attack chains and blue team responses
- Centralize logging and response with a SIEM (Splunk)
- Build deep system and network-level knowledge
- Centralize authentication and authorization with Active Directory
- Experiment with Windows domain security and policy enforcement

---

## 🎯 Skills Practiced

### 🔴 Red Team Activities
- Reconnaissance and enumeration with `nmap`, `searchsploit`, and `smbclient`
- Exploitation using `Metasploit` (vsftpd 2.3.4 backdoor, distcc), `Hydra` brute force, and manual techniques
- Web vulnerability testing against DVWA: manual SQL injection, XSS, command injection, and LFI
- Man-in-the-middle credential capture with `arpspoof`, `tcpdump`, and `Wireshark`
- Data exfiltration with `netcat`; stack buffer overflow analysis with `gcc` and `gdb`
- Privilege escalation on Linux (`linPEAS`, cron/SUID abuse) and Windows (`winPEAS`, AlwaysInstallElevated with `msfvenom`)
- 12 documented attack simulations plus 2 privilege-escalation write-ups, all executed against in-lab targets

### 🔵 Blue Team Activities
- Packet inspection with `Wireshark`, `tcpdump`
- Event log analysis on Windows (`Sysmon`, `Event Viewer`)
- Linux monitoring via `auditd` and `ufw`, with watcher scripts that raise alerts
- Splunk Enterprise with the Universal Forwarder collecting Security, System, Application, Directory Service, and DNS Server logs from the domain controller
- Splunk alert actions that block an IP or disable an AD user/computer, with input validation, pinned SSH host keys, and a least-privilege service account ([details](Defense/Splunk-Response-Actions.md))
- SSH honeypot (Cowrie) for attacker activity logging
- Active Directory configuration and management
- Group Policy creation and enforcement
- DNS troubleshooting and domain join processes

---

## 📦 Tools and Technologies

- **Red Team:** Kali Linux, Nmap, Metasploit, msfvenom, searchsploit, Hydra, smbclient, arpspoof, netcat, gcc/gdb, linPEAS, winPEAS
- **Blue Team:** Splunk Enterprise + Universal Forwarder, Sysmon, auditd, UFW, Wireshark, tcpdump, Windows Event Viewer, Cowrie
- **Infrastructure:** Proxmox, virtual bridges, static IP networking, Windows Server 2022 (Active Directory)
- **Web Security:** DVWA, Apache, MySQL, PHP
- **Scripting:** Bash, PowerShell

---

## 🧰 Directory Structure

```
Setup/                # VM, AD, DVWA, Splunk, and honeypot setup guides
Attack/                # Attack simulations and privilege-escalation write-ups
Defense/               # Detections, watcher scripts, Splunk forwarding, and response actions
screenshots/           # Proof of work
projects/              # Placeholder for future sub-projects
```

---

## 📚 Current Focus

- Web app attacks and defense (DVWA, OWASP Top 10)
- Network scanning and enumeration techniques
- Local privilege escalation on Linux & Windows
- Long-term system hardening and detection tools

---

## 🔄 Continuous Lab Growth

This lab is continuously evolving. Future upgrades include:
- VLAN simulation and isolation
- Dockerized service deployments and internal services (Pi-hole, Jellyfin, pfSense)
- Splunk detection searches mapped to MITRE ATT&CK, and additional SIEM tooling (e.g., Wazuh)
- Automated attack simulations
- Advanced Active Directory configuration (multi-DC, hybrid AD with Azure)
- Integrate Linux clients with Active Directory for authentication

---

## 👋 About Me

I'm Sujith, a cybersecurity learner building my home lab from the ground up to explore real-world security challenges.

> I break things, fix them, and document everything.

Let’s connect on [LinkedIn](https://www.linkedin.com/) or [GitHub](https://github.com/).
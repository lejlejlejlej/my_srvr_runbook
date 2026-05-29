# My Server Runbook

This repository contains reusable runbooks for Linux-based research computing workstations, remote access, user provisioning, WireGuard VPN overlays, VNC sessions, firewall hardening, backup, recovery, and routine operations.

This documentation is provided for reference only. Commands, scripts, paths, addresses, and configuration values should be reviewed and adjusted before use in any actual deployment. The contents may be updated as necessary when procedures, tools, or deployment requirements change.

The files use neutral example values. Replace all addresses, usernames, hostnames, ports, and paths before deployment.

## Contents

* `docs/linux-server-management.md` — Linux command reference for shared workstations.
* `docs/remote-access/` — component-based remote access runbook.
* `scripts/` — reusable setup, backup, and health-check scripts.
* `templates/` — configuration file starting points.

## Repository layout

```text
my_srvr_runbook/
├─ README.md
├─ docs/
│  ├─ linux-server-management.md
│  └─ remote-access/
│     ├─ README.md
│     ├─ 01-architecture.md
│     ├─ 02-cloud-wireguard-hub.md
│     ├─ 03-lab-server-wireguard-peer.md
│     ├─ 04-client-profiles.md
│     ├─ 05-vnc-user-sessions.md
│     ├─ 06-firewall-hardening.md
│     ├─ 07-operations-monitoring.md
│     ├─ 08-backup-recovery.md
│     └─ 09-troubleshooting.md
├─ scripts/
├─ templates/
└─ .gitignore
```

## Safety notes

Do not commit generated keys, issued VPN profiles, production hostnames, public IP addresses, private IP plans tied to active deployments, license files, or credential material.

Use the scripts only after reviewing the variables at the top of each file.

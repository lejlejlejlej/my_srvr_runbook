# Remote Access Runbook

This folder documents a WireGuard-based access pattern for a shared Linux research workstation. The structure is component-based and numbered in deployment order.

## Recommended reading order

1. `01-architecture.md`
2. `02-cloud-wireguard-hub.md`
3. `03-lab-server-wireguard-peer.md`
4. `04-client-profiles.md`
5. `05-vnc-user-sessions.md`
6. `06-firewall-hardening.md`
7. `07-operations-monitoring.md`
8. `08-backup-recovery.md`
9. `09-troubleshooting.md`

## Script policy

Markdown files explain the procedure, verification points, rollback notes, and operational logic. Repeatable setup actions are placed under `scripts/`. Configuration starting points are placed under `templates/`.

Do not run scripts blindly. Review the variables, paths, ports, and comments before use.

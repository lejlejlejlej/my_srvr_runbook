#!/usr/bin/env bash
# Reusable script. Run on the hub to print access service health.
set -euo pipefail

WG_INTERFACE="wg0"
WG_PORT="51820"

echo "=== $(date -Is) hub health ==="
systemctl is-active "wg-quick@${WG_INTERFACE}" || true
sysctl net.ipv4.ip_forward || true
firewall-cmd --list-ports | tr ' ' '\n' | grep "${WG_PORT}/udp" || true
firewall-cmd --direct --get-all-rules | grep FORWARD || true
wg show "${WG_INTERFACE}" || true
journalctl -u "wg-quick@${WG_INTERFACE}" -n 50 --no-pager || true

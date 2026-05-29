#!/usr/bin/env bash
# Reusable script. Run on the lab server to print VPN and VNC health.
set -euo pipefail

WG_INTERFACE="wg0"
DISPLAY_MIN="1"
DISPLAY_MAX="20"

echo "=== $(date -Is) lab server health ==="
systemctl is-active "wg-quick@${WG_INTERFACE}" || true
wg show "${WG_INTERFACE}" || true
for n in $(seq "${DISPLAY_MIN}" "${DISPLAY_MAX}"); do
  systemctl is-active --quiet "vncserver@:${n}.service" || echo "DOWN :${n}"
done
ss -lntp '( sport >= 5901 and sport <= 5920 )' || true
firewall-cmd --list-rich-rules | egrep '590|ssh|22' || true

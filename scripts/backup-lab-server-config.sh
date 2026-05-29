#!/usr/bin/env bash
# Reusable script. Run on the lab server. Archive output contains secrets; protect it.
set -euo pipefail

BACKUP_ROOT="/root"
TS="$(date +%F_%H%M)"
OUT="${BACKUP_ROOT}/backup_lab_server_${TS}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

mkdir -p "${OUT}"
tar -czf "${OUT}/etc_wireguard.tgz" /etc/wireguard 2>/dev/null || true
tar -czf "${OUT}/tigervnc_cfg.tgz" /etc/tigervnc 2>/dev/null || true
firewall-cmd --list-all > "${OUT}/firewalld_list_all.txt" 2>/dev/null || true
firewall-cmd --direct --get-all-rules > "${OUT}/firewalld_direct_rules.txt" 2>/dev/null || true
wg show > "${OUT}/wg_show.txt" 2>/dev/null || true
ss -lntp '( sport >= 5901 and sport <= 5920 )' > "${OUT}/vnc_sockets.txt" 2>/dev/null || true
sha256sum "${OUT}"/* > "${OUT}/SHA256SUMS" 2>/dev/null || true

echo "${OUT}"

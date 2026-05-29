#!/usr/bin/env bash
# Reusable script. Review display-to-user mapping before running on the lab server.
set -euo pipefail

VNC_USER_FILE="/etc/tigervnc/vncserver.users"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

install -d /etc/tigervnc

cat > "${VNC_USER_FILE}" <<'EOF'
:1=user01
:2=user02
:3=user03
:11=student01
:12=student02
:13=student03
EOF

for n in 1 2 3 11 12 13; do
  systemctl enable --now "vncserver@:${n}.service" 2>/dev/null || true
done

systemctl --no-pager --type=service | grep -E 'vncserver@:' || true

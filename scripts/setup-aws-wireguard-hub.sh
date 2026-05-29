#!/usr/bin/env bash
# Reusable script. Review and edit variables before running on a hub host.
set -euo pipefail

WG_INTERFACE="wg0"
WG_ADDRESS="10.99.0.1/24"
WG_PORT="51820"
WG_DIR="/etc/wireguard"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

if ! command -v dnf >/dev/null 2>&1; then
  echo "This script assumes a dnf-based Linux host such as Amazon Linux 2023, Fedora, Rocky, or AlmaLinux."
  exit 1
fi

dnf -y install wireguard-tools firewalld qrencode
systemctl enable --now firewalld

echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-wireguard-forward.conf
sysctl --system

install -m 700 -d "${WG_DIR}"

if [[ ! -f "${WG_DIR}/server_private.key" ]]; then
  wg genkey | tee "${WG_DIR}/server_private.key" | wg pubkey > "${WG_DIR}/server_public.key"
  chmod 600 "${WG_DIR}/server_private.key"
fi

cat > "${WG_DIR}/${WG_INTERFACE}.conf" <<EOF
[Interface]
Address = ${WG_ADDRESS}
ListenPort = ${WG_PORT}
PrivateKey = $(cat "${WG_DIR}/server_private.key")
EOF

chmod 600 "${WG_DIR}/${WG_INTERFACE}.conf"

firewall-cmd --permanent --add-port="${WG_PORT}/udp"
firewall-cmd --permanent --add-interface="${WG_INTERFACE}" || true
firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i "${WG_INTERFACE}" -o "${WG_INTERFACE}" -j ACCEPT || true
firewall-cmd --reload

systemctl enable --now "wg-quick@${WG_INTERFACE}"

printf "HUB_PUBLIC_KEY=%s\n" "$(cat "${WG_DIR}/server_public.key")"
wg show

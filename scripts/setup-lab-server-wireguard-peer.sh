#!/usr/bin/env bash
# Reusable script. Review and edit variables before running on a lab server.
set -euo pipefail

WG_INTERFACE="wg0"
LAB_SERVER_ADDRESS="10.99.0.2/24"
HUB_PUBLIC_KEY="<HUB_PUBLIC_KEY>"
HUB_ENDPOINT="<HUB_PUBLIC_IP_OR_DNS>:51820"
VPN_SUBNET_CIDR="10.99.0.0/24"
WG_DIR="/etc/wireguard"
KEY_DIR="/etc/wireguard/keys"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

if [[ "${HUB_PUBLIC_KEY}" == "<HUB_PUBLIC_KEY>" || "${HUB_ENDPOINT}" == "<HUB_PUBLIC_IP_OR_DNS>:51820" ]]; then
  echo "Edit HUB_PUBLIC_KEY and HUB_ENDPOINT before running."
  exit 1
fi

dnf -y install wireguard-tools firewalld
systemctl enable --now firewalld

install -d -m 700 -o root -g root "${KEY_DIR}"

if [[ ! -f "${KEY_DIR}/lab_server_private.key" ]]; then
  wg genkey | tee "${KEY_DIR}/lab_server_private.key" | wg pubkey > "${KEY_DIR}/lab_server_public.key"
  chmod 600 "${KEY_DIR}/lab_server_private.key"
fi

cat > "${WG_DIR}/${WG_INTERFACE}.conf" <<EOF
[Interface]
Address = ${LAB_SERVER_ADDRESS}
PrivateKey = $(cat "${KEY_DIR}/lab_server_private.key")

[Peer]
PublicKey = ${HUB_PUBLIC_KEY}
Endpoint = ${HUB_ENDPOINT}
AllowedIPs = ${VPN_SUBNET_CIDR}
PersistentKeepalive = 25
EOF

chmod 600 "${WG_DIR}/${WG_INTERFACE}.conf"
systemctl enable --now "wg-quick@${WG_INTERFACE}"

printf "LAB_SERVER_PUBLIC_KEY=%s\n" "$(cat "${KEY_DIR}/lab_server_public.key")"
wg show

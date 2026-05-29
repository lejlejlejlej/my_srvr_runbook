#!/usr/bin/env bash
# Reusable script. Review the user/IP map before running on the hub.
set -euo pipefail

WG_INTERFACE="wg0"
NET_PREFIX="10.99.0"
VPN_PREFIX_LENGTH="24"
WG_PORT="51820"
ADMIN_USER="ec2-user"
SERVER_PUBLIC_KEY_FILE="/etc/wireguard/server_public.key"
CLIENT_DIR="/etc/wireguard/clients"
OUT_DIR="/home/${ADMIN_USER}/wg-profiles"
HUB_ENDPOINT="<HUB_PUBLIC_IP_OR_DNS>"
DNS_SERVER="1.1.1.1"

# Edit this map before running.
declare -A USER_IP_LAST_OCTET=(
  [user01]=101
  [user02]=102
  [user03]=103
  [student01]=111
  [student02]=112
  [student03]=113
)

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

if [[ "${HUB_ENDPOINT}" == "<HUB_PUBLIC_IP_OR_DNS>" ]]; then
  echo "Edit HUB_ENDPOINT before running."
  exit 1
fi

[[ -f "${SERVER_PUBLIC_KEY_FILE}" ]] || { echo "Missing ${SERVER_PUBLIC_KEY_FILE}"; exit 1; }
systemctl is-active --quiet "wg-quick@${WG_INTERFACE}" || { echo "WireGuard ${WG_INTERFACE} is not active."; exit 1; }

srv_pub="$(cat "${SERVER_PUBLIC_KEY_FILE}")"
install -d -m 700 "${CLIENT_DIR}"
install -d -m 700 -o "${ADMIN_USER}" -g "${ADMIN_USER}" "${OUT_DIR}"

for name in "${!USER_IP_LAST_OCTET[@]}"; do
  last="${USER_IP_LAST_OCTET[$name]}"
  ip="${NET_PREFIX}.${last}"
  key="${CLIENT_DIR}/${name}.key"
  pub="${CLIENT_DIR}/${name}.pub"
  cfg="${OUT_DIR}/${name}.conf"

  if [[ ! -f "${key}" || ! -f "${pub}" ]]; then
    wg genkey | tee "${key}" | wg pubkey > "${pub}"
    chmod 600 "${key}"
  fi

  wg set "${WG_INTERFACE}" peer "$(cat "${pub}")" allowed-ips "${ip}/32" persistent-keepalive 25

  if ! grep -q "AllowedIPs = ${ip}/32" "/etc/wireguard/${WG_INTERFACE}.conf"; then
    cat >> "/etc/wireguard/${WG_INTERFACE}.conf" <<EOF

[Peer]
# ${name}
PublicKey = $(cat "${pub}")
AllowedIPs = ${ip}/32
PersistentKeepalive = 25
EOF
  fi

  cat > "${cfg}" <<EOF
[Interface]
Address = ${ip}/${VPN_PREFIX_LENGTH}
PrivateKey = $(cat "${key}")
DNS = ${DNS_SERVER}

[Peer]
PublicKey = ${srv_pub}
Endpoint = ${HUB_ENDPOINT}:${WG_PORT}
AllowedIPs = ${NET_PREFIX}.0/${VPN_PREFIX_LENGTH}
PersistentKeepalive = 25
EOF
  chown "${ADMIN_USER}:${ADMIN_USER}" "${cfg}"
  chmod 600 "${cfg}"
done

systemctl restart "wg-quick@${WG_INTERFACE}"
ls -l "${OUT_DIR}"
wg show

#!/usr/bin/env bash
# Reusable script. Review MODE and network variables before running.
set -euo pipefail

MODE="hub"          # hub or lab-server
WG_INTERFACE="wg0"
WG_PORT="51820"
VPN_SUBNET_CIDR="10.99.0.0/24"
VNC_PORT_RANGE="5901-5920"
ALLOW_SSH_FROM_VPN="yes"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root."
  exit 1
fi

systemctl enable --now firewalld

if [[ "${MODE}" == "hub" ]]; then
  firewall-cmd --permanent --add-port="${WG_PORT}/udp"
  firewall-cmd --permanent --add-interface="${WG_INTERFACE}" || true
  firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i "${WG_INTERFACE}" -o "${WG_INTERFACE}" -j ACCEPT || true

  if [[ "${ALLOW_SSH_FROM_VPN}" == "yes" ]]; then
    firewall-cmd --permanent --zone=public --add-rich-rule="rule family=\"ipv4\" source address=\"${VPN_SUBNET_CIDR}\" service name=\"ssh\" accept" || true
  fi
elif [[ "${MODE}" == "lab-server" ]]; then
  firewall-cmd --permanent --zone=public --add-rich-rule="rule family=\"ipv4\" source address=\"${VPN_SUBNET_CIDR}\" port protocol=\"tcp\" port=\"${VNC_PORT_RANGE}\" accept" || true
  firewall-cmd --permanent --zone=public --add-rich-rule="rule family=\"ipv4\" port protocol=\"tcp\" port=\"${VNC_PORT_RANGE}\" reject" || true
else
  echo "MODE must be hub or lab-server."
  exit 1
fi

firewall-cmd --reload
firewall-cmd --list-rich-rules
firewall-cmd --direct --get-all-rules || true

# 03 — Lab Server WireGuard Peer

## Purpose

The lab server joins the WireGuard overlay and hosts SSH, VNC, or other internal services reachable by authorized VPN clients.

## Preparation

Install required packages:

```bash
sudo dnf -y install wireguard-tools firewalld
sudo systemctl enable --now firewalld
```

Move old WireGuard configs aside before creating a new `wg0.conf`:

```bash
sudo tar -czf /root/wireguard_before_remote_access_$(date +%F_%H%M).tgz /etc/wireguard 2>/dev/null || true
sudo mkdir -p /etc/wireguard/legacy
sudo mv -n /etc/wireguard/*.conf /etc/wireguard/legacy/ 2>/dev/null || true
```

## Setup script

Review variables first, then run:

```bash
sudo bash scripts/setup-lab-server-wireguard-peer.sh
```

The script creates `/etc/wireguard/keys`, generates the peer keypair, writes `/etc/wireguard/wg0.conf`, and starts `wg-quick@wg0`.

## Register the lab server on the hub

On the hub:

```bash
LAB_SERVER_PUB='<LAB_SERVER_PUBLIC_KEY>'
sudo wg set wg0 peer "$LAB_SERVER_PUB" allowed-ips <LAB_SERVER_VPN_IP>/32 persistent-keepalive 25
```

Persist the peer in `/etc/wireguard/wg0.conf`:

```ini
[Peer]
# lab-server01
PublicKey = <LAB_SERVER_PUBLIC_KEY>
AllowedIPs = <LAB_SERVER_VPN_IP>/32
PersistentKeepalive = 25
```

Restart and verify:

```bash
sudo systemctl restart wg-quick@wg0
sudo wg show
```

## Verify from the lab server

```bash
sudo wg show
ip addr show wg0
ping -c2 <VPN_HUB_IP>
```

## Verify from the hub

```bash
ping -c2 <LAB_SERVER_VPN_IP>
nc -vz <LAB_SERVER_VPN_IP> 5901
```

The VNC test only passes after VNC is configured and listening.

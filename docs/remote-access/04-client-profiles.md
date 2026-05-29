# 04 — Client Profiles

## Purpose

Client profiles allow users to reach the VPN overlay without routing their normal internet traffic through the lab.

## Profile template

Use `templates/wireguard-client.conf` as the starting point.

```ini
[Interface]
Address = <CLIENT_VPN_IP>/<VPN_PREFIX_LENGTH>
PrivateKey = <CLIENT_PRIVATE_KEY>
DNS = <DNS_SERVER>

[Peer]
PublicKey = <HUB_PUBLIC_KEY>
Endpoint = <HUB_PUBLIC_ENDPOINT>:<WG_PORT>
AllowedIPs = <VPN_SUBNET_CIDR>
PersistentKeepalive = 25
```

`AllowedIPs` should normally be the VPN overlay only, not `0.0.0.0/0`, unless full-tunnel routing is intentional.

## Generate profiles

Review the map in the script first, then run on the hub:

```bash
sudo bash scripts/generate-wireguard-client-profiles.sh
```

The script writes profiles under `/home/<ADMIN_USER>/wg-profiles/` by default. Treat those files as secrets.

## Client import

Windows and macOS:

```text
WireGuard app -> Add Tunnel -> Import from file -> Activate
```

Linux:

```bash
sudo mkdir -p /etc/wireguard
sudo chmod 700 /etc/wireguard
sudo cp ~/Downloads/user01.conf /etc/wireguard/
sudo chmod 600 /etc/wireguard/user01.conf
sudo wg-quick up /etc/wireguard/user01.conf
```

## Client verification

Windows PowerShell:

```powershell
Get-NetIPAddress | ? IPAddress -like '<VPN_PREFIX>.*'
ping <VPN_HUB_IP> -n 2
ping <LAB_SERVER_VPN_IP> -n 2
Test-NetConnection <LAB_SERVER_VPN_IP> -Port 5901
```

Linux/macOS:

```bash
ip a | grep '<VPN_PREFIX>'
ping -c2 <VPN_HUB_IP>
ping -c2 <LAB_SERVER_VPN_IP>
nc -vz <LAB_SERVER_VPN_IP> 5901
```

## Remove a client

On the hub:

```bash
CLIENT_PUB='<CLIENT_PUBLIC_KEY>'
sudo wg set wg0 peer "$CLIENT_PUB" remove
sudo systemctl restart wg-quick@wg0
```

Also remove the matching `[Peer]` block from `/etc/wireguard/wg0.conf`.

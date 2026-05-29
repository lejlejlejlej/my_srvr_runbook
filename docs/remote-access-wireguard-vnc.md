# Remote Access Runbook for Research Workstations

This runbook describes a generic remote access pattern for a shared Linux workstation using a WireGuard hub, routed VPN access, and optional VNC sessions for graphical workloads.

All names, addresses, paths, and ports are examples. Replace placeholders before deployment.

## 1. Scope

The pattern covers:

- A cloud or perimeter Linux VM acting as a WireGuard hub.
- A Linux research workstation joining the VPN as a peer.
- End-user VPN profiles routed only to the lab overlay network.
- Optional VNC sessions for graphical tools.
- Firewall rules, operations checks, backup, recovery, and troubleshooting.

The pattern does not include generated keys, issued client profiles, license files, or production hostnames.

## 2. Reference topology

```text
User laptop
   |
   | WireGuard UDP <WG_PORT>
   v
VPN hub
   |
   | routed overlay network
   v
Research workstation
   |
   +-- SSH
   +-- VNC displays, if enabled
   +-- local-only license/service ports, if applicable
```

## 3. Example addressing plan

Use documentation placeholders or a private range reserved for your lab.

```text
VPN overlay:        <VPN_SUBNET_CIDR>        # example: 10.99.0.0/24
VPN hub:            <VPN_HUB_IP>             # example: 10.99.0.1
Workstation peer:   <WORKSTATION_VPN_IP>     # example: 10.99.0.2
Users:              <USER_VPN_RANGE>         # example: 10.99.0.101-10.99.0.150
```

Recommended allocation:

```text
.1-.20      infrastructure
.21-.100    reserved
.101+       end users
```

## 4. Port policy

| Service | Location | Exposure |
|---|---:|---|
| WireGuard | VPN hub | Public UDP only on `<WG_PORT>` |
| SSH to hub | VPN hub | Prefer VPN-only after bootstrap |
| SSH to workstation | Workstation | VPN-only or local-admin-only |
| VNC | Workstation | VPN-only |
| License or internal service ports | Workstation | Local-only unless explicitly required |

Do not expose VNC directly to the public internet.

## 5. Hub provisioning

### 5.1 AWS EC2 hub example

A small cloud VM is enough for a lightweight WireGuard hub because it only forwards encrypted VPN traffic. For a small lab or research group, start with this baseline and resize only if monitoring shows sustained CPU or network pressure.

Example launch settings:

```text
Cloud provider:        AWS EC2
Region:                nearest practical region to users, example: ap-southeast-1
AMI:                   Amazon Linux 2023, x86_64
Instance type:         t3.micro
Fallback size:         t3.small if more headroom is needed
Key pair:              ED25519 or RSA key pair
Storage:               8 GiB gp3 minimum
Inbound rule 1:         UDP <WG_PORT> from 0.0.0.0/0
Inbound rule 2:         TCP 22 from your current public IP only, temporary
Outbound:              default allow all
```

Use an Elastic IP or equivalent static public address if client profiles will be distributed. Without a stable public endpoint, every public IP change requires updating all client profiles and the workstation peer.

Paste this cloud-init block as EC2 user data. Replace `<VPN_HUB_IP_CIDR>` and `<WG_PORT>` before launching.

```yaml
#cloud-config
runcmd:
  - dnf -y install wireguard-tools firewalld qrencode
  - systemctl enable --now firewalld
  - bash -lc 'echo net.ipv4.ip_forward=1 > /etc/sysctl.d/99-wireguard-forward.conf && sysctl --system'
  - bash -lc 'install -m 700 -d /etc/wireguard'
  - bash -lc 'wg genkey | tee /etc/wireguard/server_private.key | wg pubkey > /etc/wireguard/server_public.key'
  - bash -lc 'chmod 600 /etc/wireguard/server_private.key'
  - bash -lc "cat >/etc/wireguard/wg0.conf <<'EOF'
[Interface]
Address = <VPN_HUB_IP_CIDR>
ListenPort = <WG_PORT>
PrivateKey = $(cat /etc/wireguard/server_private.key)
EOF"
  - firewall-cmd --permanent --add-port=<WG_PORT>/udp
  - firewall-cmd --reload
  - systemctl enable --now wg-quick@wg0
  - bash -lc 'pub=$(cat /etc/wireguard/server_public.key); ip=$(curl -s http://checkip.amazonaws.com || true); printf "HUB_PUBLIC_IP=%s\nHUB_PUBLIC_KEY=%s\n" "$ip" "$pub" > /root/WG_INFO.txt'
  - bash -lc 'chmod 600 /root/WG_INFO.txt'
```

After launch, verify the hub:

```bash
sudo cat /root/WG_INFO.txt
sudo wg show
sudo firewall-cmd --list-ports
sudo sysctl net.ipv4.ip_forward
```

If connecting from Windows using OpenSSH:

```powershell
mkdir $env:USERPROFILE\.ssh -Force
Copy-Item "$HOME\Downloads\<KEY>.pem" $env:USERPROFILE\.ssh\
icacls $env:USERPROFILE\.ssh\<KEY>.pem /inheritance:r
icacls $env:USERPROFILE\.ssh\<KEY>.pem /grant:r "$($env:USERNAME):(R)"
ssh -i $env:USERPROFILE\.ssh\<KEY>.pem ec2-user@<HUB_PUBLIC_IP_OR_DNS>
```

Common AWS bootstrap issues:

- EC2 Instance Connect may fail if the security group only allows SSH from your local public IP. Use local OpenSSH or temporarily allow the required source, then remove it.
- Use `-i` for the SSH identity file, not `-I`.
- Keep TCP 22 temporary. The target state is public UDP for WireGuard only, with SSH reachable through the VPN or through a short maintenance rule.
- Confirm that the cloud firewall and the host firewall both allow UDP `<WG_PORT>`.

### 5.2 Generic Linux hub bootstrap

Install basic packages on the hub:

```bash
sudo dnf -y install wireguard-tools firewalld qrencode
sudo systemctl enable --now firewalld
```

Enable packet forwarding:

```bash
echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-wireguard-forward.conf
sudo sysctl --system
```

Create the WireGuard directory and server keys:

```bash
sudo install -m 700 -d /etc/wireguard
sudo sh -c 'wg genkey | tee /etc/wireguard/server_private.key | wg pubkey > /etc/wireguard/server_public.key'
sudo chmod 600 /etc/wireguard/server_private.key
```

Create `/etc/wireguard/wg0.conf`:

```ini
[Interface]
Address = <VPN_HUB_IP>/<VPN_PREFIX_LENGTH>
ListenPort = <WG_PORT>
PrivateKey = <HUB_PRIVATE_KEY>
```

Open the WireGuard UDP port:

```bash
sudo firewall-cmd --permanent --add-port=<WG_PORT>/udp
sudo firewall-cmd --reload
```

Start the service:

```bash
sudo systemctl enable --now wg-quick@wg0
sudo wg show
```

Allow routed peer-to-peer traffic inside the overlay:

```bash
sudo firewall-cmd --permanent --add-interface=wg0
sudo firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i wg0 -o wg0 -j ACCEPT
sudo firewall-cmd --reload
```

## 6. Workstation peer setup

Install packages on the workstation:

```bash
sudo dnf -y install wireguard-tools firewalld
sudo systemctl enable --now firewalld
```

Create keys:

```bash
sudo install -d -m 700 -o root -g root /etc/wireguard/keys
sudo sh -c 'wg genkey | tee /etc/wireguard/keys/workstation_private.key | wg pubkey > /etc/wireguard/keys/workstation_public.key'
sudo chmod 600 /etc/wireguard/keys/workstation_private.key
sudo cat /etc/wireguard/keys/workstation_public.key
```

Create `/etc/wireguard/wg0.conf` on the workstation:

```ini
[Interface]
Address = <WORKSTATION_VPN_IP>/<VPN_PREFIX_LENGTH>
PrivateKey = <WORKSTATION_PRIVATE_KEY>

[Peer]
PublicKey = <HUB_PUBLIC_KEY>
Endpoint = <HUB_PUBLIC_ENDPOINT>:<WG_PORT>
AllowedIPs = <VPN_SUBNET_CIDR>
PersistentKeepalive = 25
```

Start and verify:

```bash
sudo chmod 600 /etc/wireguard/wg0.conf
sudo systemctl enable --now wg-quick@wg0
sudo wg show
ping -c2 <VPN_HUB_IP>
```

Register the workstation peer on the hub:

```bash
WORKSTATION_PUB='<WORKSTATION_PUBLIC_KEY>'

sudo wg set wg0 peer "$WORKSTATION_PUB" allowed-ips <WORKSTATION_VPN_IP>/32 persistent-keepalive 25

sudo tee -a /etc/wireguard/wg0.conf >/dev/null <<EOF

[Peer]
# research-workstation
PublicKey = $WORKSTATION_PUB
AllowedIPs = <WORKSTATION_VPN_IP>/32
PersistentKeepalive = 25
EOF

sudo systemctl restart wg-quick@wg0
sudo wg show
```

## 7. Client profile template

Keep issued client profiles outside Git.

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

Register each client on the hub:

```bash
CLIENT_PUB='<CLIENT_PUBLIC_KEY>'
sudo wg set wg0 peer "$CLIENT_PUB" allowed-ips <CLIENT_VPN_IP>/32 persistent-keepalive 25
```

Persist the peer in `/etc/wireguard/wg0.conf`:

```ini
[Peer]
# user01
PublicKey = <CLIENT_PUBLIC_KEY>
AllowedIPs = <CLIENT_VPN_IP>/32
PersistentKeepalive = 25
```

## 8. VNC session mapping

Example mapping:

```text
user01 -> display :1 -> TCP 5901
user02 -> display :2 -> TCP 5902
user03 -> display :3 -> TCP 5903
```

Rule:

```text
VNC display :N = TCP port 5900 + N
```

Example `/etc/tigervnc/vncserver.users`:

```text
:1=user01
:2=user02
:3=user03
```

Enable the VNC services:

```bash
for n in 1 2 3; do
  sudo systemctl enable --now "vncserver@:${n}.service"
done
```

Configure VNC to listen beyond localhost only when the firewall restricts access to VPN sources:

```bash
sudo install -d /etc/tigervnc
sudo sed -i 's/^#\?localhost.*/localhost=0/' /etc/tigervnc/vncserver-config-defaults 2>/dev/null || true
grep -q '^localhost=' /etc/tigervnc/vncserver-config-defaults || echo 'localhost=0' | sudo tee -a /etc/tigervnc/vncserver-config-defaults
```

Optional display defaults:

```bash
sudo tee -a /etc/tigervnc/vncserver-config-defaults >/dev/null <<'EOF'
geometry=1920x1080
alwaysshared=1
EOF
```

Restart services:

```bash
for n in 1 2 3; do
  sudo systemctl restart "vncserver@:${n}.service"
done
```

Verify listeners:

```bash
sudo ss -lntp '( sport >= 5901 and sport <= 5999 )'
```

## 9. Workstation firewall policy

Allow VNC only from the VPN overlay:

```bash
sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" source address="<VPN_SUBNET_CIDR>" port protocol="tcp" port="5901-5999" accept'
sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" port protocol="tcp" port="5901-5999" reject'
sudo firewall-cmd --reload
```

Rollback if a rule blocks needed access:

```bash
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" source address="<VPN_SUBNET_CIDR>" port protocol="tcp" port="5901-5999" accept' 2>/dev/null || true
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" port protocol="tcp" port="5901-5999" reject' 2>/dev/null || true
sudo firewall-cmd --reload
```

For local-only internal services, block external access and confirm loopback still works:

```bash
sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" port protocol="tcp" port="<SERVICE_PORT>" reject'
sudo firewall-cmd --reload
nc -vz 127.0.0.1 <SERVICE_PORT>
```

## 10. Client usage

After importing the client profile into the WireGuard app or `wg-quick`, verify:

```bash
ping -c2 <VPN_HUB_IP>
ping -c2 <WORKSTATION_VPN_IP>
nc -vz <WORKSTATION_VPN_IP> 5901
```

For Windows PowerShell:

```powershell
ping <VPN_HUB_IP> -n 2
ping <WORKSTATION_VPN_IP> -n 2
Test-NetConnection <WORKSTATION_VPN_IP> -Port 5901
```

Connect through a VNC viewer using:

```text
<WORKSTATION_VPN_IP>:<DISPLAY_NUMBER>
```

Example:

```text
10.99.0.2:1
```

## 11. Operations checks

Hub:

```bash
sudo wg show
sysctl net.ipv4.ip_forward
sudo firewall-cmd --direct --get-all-rules | grep FORWARD
sudo firewall-cmd --list-ports
systemctl is-active wg-quick@wg0
journalctl -u wg-quick@wg0 -n 100 --no-pager
```

Workstation:

```bash
sudo wg show
for n in 1 2 3; do systemctl is-active --quiet "vncserver@:${n}.service" || echo "DOWN :$n"; done
sudo ss -lntp '( sport >= 5901 and sport <= 5999 )'
sudo firewall-cmd --list-rich-rules | egrep '590|<SERVICE_PORT>' || true
```

Connected peer inventory:

```bash
sudo wg show all dump | awk -F'\t' -v now="$(date +%s)" '
NR>1 {age=now-$6; printf "%-22s %-18s age=%4ss rx=%10s tx=%10s\n",$5,$4,age,$7,$8}'
```

## 12. Backup scope

Back up the hub:

```text
/etc/wireguard/
firewalld rule snapshots
issued profile inventory, if stored locally
```

Back up the workstation:

```text
/etc/wireguard/
/etc/tigervnc/vncserver.users
/etc/tigervnc/vncserver-config-defaults
firewalld rule snapshots
service unit files for local services
```

One-shot backup pattern:

```bash
sudo -i
TS=$(date +%F_%H%M)
OUT=/root/backup_remote_access_${TS}
mkdir -p "$OUT"
tar -czf "$OUT/etc_wireguard.tgz" /etc/wireguard
firewall-cmd --list-all > "$OUT/firewalld_list_all.txt"
firewall-cmd --direct --get-all-rules > "$OUT/firewalld_direct_rules.txt"
sha256sum "$OUT"/* > "$OUT/SHA256SUMS"
echo "$OUT"
```

Archives containing keys or profiles must be encrypted and stored in a restricted location.

## 13. Recovery outline

### Hub replacement

1. Launch a replacement Linux VM.
2. Reinstall `wireguard-tools` and `firewalld`.
3. Restore `/etc/wireguard`.
4. Reapply the WireGuard UDP firewall rule.
5. Reapply the `wg0` forwarding rule.
6. Start `wg-quick@wg0`.
7. Confirm handshakes with `wg show`.

### Workstation replacement

1. Reinstall WireGuard, VNC packages, and desktop environment packages.
2. Restore `/etc/wireguard` and `/etc/tigervnc`.
3. Start `wg-quick@wg0`.
4. Start VNC services.
5. Reapply firewall rules.
6. Test from the hub, then from a client.

### Compromised client profile

```bash
CLIENT_PUB='<CLIENT_PUBLIC_KEY>'
sudo wg set wg0 peer "$CLIENT_PUB" remove
sudo systemctl restart wg-quick@wg0
```

Then remove the peer block from `/etc/wireguard/wg0.conf`, generate a new client key pair, and issue a replacement profile through a secure channel.

## 14. Troubleshooting

### No VPN handshake

Check:

```bash
sudo systemctl status wg-quick@wg0 --no-pager
sudo wg show
sudo firewall-cmd --list-ports
```

Common causes:

- Wrong endpoint address or port.
- UDP blocked by cloud firewall, router, or host firewall.
- Mismatched public/private keys.
- Wrong `AllowedIPs`.
- Service not running.

### Handshake works but workstation is unreachable

Check hub forwarding:

```bash
sysctl net.ipv4.ip_forward
sudo firewall-cmd --direct --get-all-rules | grep FORWARD
```

Reapply if needed:

```bash
sudo firewall-cmd --permanent --add-interface=wg0
sudo firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i wg0 -o wg0 -j ACCEPT
sudo firewall-cmd --reload
```

### VNC port unreachable

Check service and binding:

```bash
sudo systemctl status 'vncserver@:1.service' --no-pager
sudo ss -lntp '( sport >= 5901 and sport <= 5999 )'
sudo firewall-cmd --list-rich-rules | grep 590
```

If VNC is bound only to localhost, either use SSH tunneling or set `localhost=0` with a VPN-only firewall policy.

### User cannot log in to VNC

Check:

```bash
id user01
sudo -u user01 ls -la /home/user01/.vnc
sudo -u user01 tail -n 100 /home/user01/.vnc/*.log
```

Confirm the user has set a VNC password and has a valid desktop startup file.

## 15. Change control

Before changing topology, firewall policy, or user allocation:

1. Update this runbook first.
2. Confirm a rollback path.
3. Keep one independent admin access path open.
4. Test with one account.
5. Record the change date and reason.

## 16. Decommission procedure

1. Revoke all client peers.
2. Remove issued profiles from distribution folders.
3. Stop WireGuard services on the hub and workstation.
4. Remove firewall rules.
5. Archive final configuration snapshots.
6. Destroy private keys and generated profiles that are no longer needed.
7. Terminate cloud resources if used.

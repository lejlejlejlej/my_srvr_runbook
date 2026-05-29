# 09 — Troubleshooting

## SSH to hub fails

From Windows:

```powershell
Test-NetConnection <HUB_PUBLIC_IP_OR_DNS> -Port 22
```

Common causes:

```text
security group does not allow current public IP
wrong SSH username
wrong key path
using -I instead of -i
private key file permissions too open
local network blocks outbound TCP 22
```

Fix key permissions:

```powershell
icacls $env:USERPROFILE\.ssh\<KEY>.pem /inheritance:r
icacls $env:USERPROFILE\.ssh\<KEY>.pem /grant:r "$($env:USERNAME):(R)"
```

## WireGuard has no handshake

Check both ends:

```bash
sudo systemctl status wg-quick@wg0 --no-pager
sudo wg show
```

Check hub UDP exposure:

```bash
sudo firewall-cmd --list-ports | grep <WG_PORT>
sudo tcpdump -ni any udp port <WG_PORT> -c 10
```

Check peer keys and endpoint:

```bash
grep -E 'Endpoint|PublicKey|AllowedIPs' /etc/wireguard/wg0.conf
```

## Handshake works but client cannot reach lab server

Reapply hub forwarding:

```bash
sudo firewall-cmd --permanent --add-interface=wg0
sudo firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i wg0 -o wg0 -j ACCEPT
sudo firewall-cmd --reload
```

Check from the hub:

```bash
ping -c2 <LAB_SERVER_VPN_IP>
nc -vz <LAB_SERVER_VPN_IP> 5901
```

## VNC port fails

Check service state:

```bash
sudo systemctl status 'vncserver@:1.service' --no-pager
```

Check binding:

```bash
sudo ss -lntp '( sport >= 5901 and sport <= 5920 )'
```

If bound to localhost only:

```bash
sudo sed -i 's/^#\?localhost.*/localhost=0/' /etc/tigervnc/vncserver-config-defaults
sudo systemctl restart 'vncserver@:1.service'
```

## Firewall rule blocks access

Remove VNC allow/reject rich rules and open temporarily:

```bash
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" source address="<VPN_SUBNET_CIDR>" port protocol="tcp" port="5901-5920" accept' 2>/dev/null || true
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" port protocol="tcp" port="5901-5920" reject' 2>/dev/null || true
sudo firewall-cmd --reload
sudo firewall-cmd --add-port=5901-5920/tcp
```

## Client profile is wrong

Regenerate and reissue the profile. Do not reuse compromised private keys.

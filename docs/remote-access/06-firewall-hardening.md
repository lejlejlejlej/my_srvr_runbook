# 06 — Firewall Hardening

## Target state

```text
Hub public exposure:        UDP <WG_PORT> only
Hub SSH:                    temporary public access during bootstrap, then VPN-only where practical
Lab server VNC:             VPN-only
Lab server internal ports:  local-only unless explicitly required
```

## Cloud security group

For the hub, keep only:

```text
UDP <WG_PORT> from 0.0.0.0/0
```

Use temporary SSH from your current public IP only during maintenance:

```text
TCP 22 from <YOUR_PUBLIC_IP>/32
```

Remove the temporary SSH rule after confirming VPN access.

## Hub host firewall

Review and run:

```bash
sudo bash scripts/harden-remote-access-firewall.sh
```

The script can apply:

- WireGuard UDP allow rule;
- overlay-to-overlay forwarding;
- optional SSH allow from the overlay;
- VNC allow/reject policy on the lab server when run with the correct mode.

## Manual hub forwarding rule

```bash
sudo firewall-cmd --permanent --add-interface=wg0
sudo firewall-cmd --permanent --direct --add-rule ipv4 filter FORWARD 0 -i wg0 -o wg0 -j ACCEPT
sudo firewall-cmd --reload
```

## Lab server VNC VPN-only rule

Allow the overlay first:

```bash
sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" source address="<VPN_SUBNET_CIDR>" port protocol="tcp" port="5901-5920" accept'
```

Then reject everyone else:

```bash
sudo firewall-cmd --permanent --zone=public --add-rich-rule='rule family="ipv4" port protocol="tcp" port="5901-5920" reject'
sudo firewall-cmd --reload
```

## Rollback VNC firewall lockout

```bash
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" source address="<VPN_SUBNET_CIDR>" port protocol="tcp" port="5901-5920" accept' 2>/dev/null || true
sudo firewall-cmd --permanent --zone=public --remove-rich-rule='rule family="ipv4" port protocol="tcp" port="5901-5920" reject' 2>/dev/null || true
sudo firewall-cmd --reload
sudo firewall-cmd --add-port=5901-5920/tcp
```

## SSH daemon hardening

```bash
sudo sed -i -E 's/^#?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo systemctl restart sshd
```

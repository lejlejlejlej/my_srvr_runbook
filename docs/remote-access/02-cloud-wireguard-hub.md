# 02 — Cloud WireGuard Hub

## Purpose

The hub accepts public WireGuard traffic and routes VPN peers to each other through the overlay network.

## AWS EC2 example

A small EC2 instance is enough for a lightweight WireGuard hub.

```text
Cloud provider:        AWS EC2
Region:                nearest practical region to users, example: ap-southeast-1
AMI:                   Amazon Linux 2023, x86_64
Instance type:         t3.micro
Fallback size:         t3.small if more headroom is needed
Storage:               8 GiB gp3 minimum
Inbound rule 1:         UDP <WG_PORT> from 0.0.0.0/0
Inbound rule 2:         TCP 22 from your current public IP only, temporary
Outbound:               allow all, unless your site policy says otherwise
```

Attach an Elastic IP if the hub endpoint must remain stable.

## Bootstrap script

Review variables first, then run:

```bash
sudo bash scripts/setup-aws-wireguard-hub.sh
```

The script installs WireGuard and firewalld, enables forwarding, creates hub keys, writes `/etc/wireguard/wg0.conf`, opens UDP `<WG_PORT>`, adds the intra-overlay forwarding rule, and starts `wg-quick@wg0`.

## Optional EC2 user-data form

For first-launch bootstrap, the same logic can be placed in EC2 user data. Prefer reviewing `scripts/setup-aws-wireguard-hub.sh` first and pasting only the parts that match your deployment.

## First login from Windows OpenSSH

```powershell
mkdir $env:USERPROFILE\.ssh -Force
Copy-Item "$HOME\Downloads\<KEY>.pem" $env:USERPROFILE\.sshicacls $env:USERPROFILE\.ssh\<KEY>.pem /inheritance:r
icacls $env:USERPROFILE\.ssh\<KEY>.pem /grant:r "$($env:USERNAME):(R)"
ssh -i $env:USERPROFILE\.ssh\<KEY>.pem ec2-user@<HUB_PUBLIC_IP_OR_DNS>
```

Use lowercase `-i`, not uppercase `-I`.

## Verify the hub

```bash
sudo wg show
ip addr show wg0
sudo firewall-cmd --list-ports
sudo firewall-cmd --direct --get-all-rules | grep FORWARD
sysctl net.ipv4.ip_forward
systemctl is-active wg-quick@wg0
```

Expected state:

```text
wg0 is active
UDP <WG_PORT> is open
net.ipv4.ip_forward = 1
FORWARD rule allows wg0 to wg0
```

## Add a lab server peer

The lab server peer is registered after its public key is generated. See `03-lab-server-wireguard-peer.md`.

# 05 — VNC User Sessions

## Purpose

VNC gives each user a graphical session on the lab server through the VPN overlay.

## Display rule

```text
VNC display :N = TCP port 5900 + N
```

Examples:

```text
user01 -> display :1 -> TCP 5901
user02 -> display :2 -> TCP 5902
student01 -> display :11 -> TCP 5911
```

## User map

Use `templates/vncserver.users` as the starting point.

Create or update `/etc/tigervnc/vncserver.users`:

```text
:1=user01
:2=user02
:3=user03
```

Or review and run:

```bash
sudo bash scripts/configure-vnc-users.sh
```

## Global VNC defaults

Review and run:

```bash
sudo bash scripts/configure-vnc-defaults.sh
```

This sets non-localhost binding for VPN access and applies basic geometry/shared-session defaults.

## Per-user password

Each user should set their own VNC password:

```bash
su - user01 -c 'vncpasswd'
```

## Start VNC services

```bash
for n in $(seq 1 20); do
  sudo systemctl enable --now "vncserver@:${n}.service" 2>/dev/null || true
done
```

## Verify listening ports

```bash
sudo ss -lntp '( sport >= 5901 and sport <= 5920 )'
```

Expected binding:

```text
0.0.0.0:5901
0.0.0.0:5902
```

`127.0.0.1:5901` means the VNC service is bound to localhost only.

## Restart one display

```bash
sudo systemctl restart 'vncserver@:7.service'
```

## Logs

```bash
sudo -u user01 tail -n 100 /home/user01/.vnc/$(hostname):1.log
```

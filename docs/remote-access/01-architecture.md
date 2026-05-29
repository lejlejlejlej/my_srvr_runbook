# 01 — Architecture

## Scope

This runbook covers a remote access pattern for shared Linux research workstations:

- a cloud or perimeter Linux VM acting as a WireGuard hub;
- a Linux workstation joining the VPN as a peer;
- client VPN profiles routed only to the overlay network;
- optional VNC sessions for graphical workloads;
- firewall rules, monitoring, backup, recovery, and troubleshooting.

The runbook does not include generated keys, issued client profiles, production hostnames, license files, or active deployment identifiers.

## Reference topology

```text
User laptop
   |
   | WireGuard UDP <WG_PORT>
   v
VPN hub
   |
   | routed overlay network
   v
Lab server / research workstation
   |
   +-- SSH, if allowed
   +-- VNC displays, if enabled
   +-- local-only internal service ports, if applicable
```

## Example addressing plan

Use documentation placeholders or a private range reserved for your lab.

```text
VPN overlay:        <VPN_SUBNET_CIDR>        # example: 10.99.0.0/24
VPN hub:            <VPN_HUB_IP>             # example: 10.99.0.1
Lab server peer:    <LAB_SERVER_VPN_IP>      # example: 10.99.0.2
Users:              <USER_VPN_RANGE>         # example: 10.99.0.101-10.99.0.150
```

Recommended allocation:

```text
.1-.20      infrastructure
.21-.100    reserved
.101+       end users
```

## Port policy

| Service | Location | Exposure |
|---|---:|---|
| WireGuard | VPN hub | Public UDP only on `<WG_PORT>` |
| SSH to hub | VPN hub | Temporary public access during bootstrap, then VPN-only where practical |
| SSH to lab server | Lab server | VPN-only or local-admin-only |
| VNC | Lab server | VPN-only |
| Internal services | Lab server | Local-only unless explicitly required |

Do not expose VNC directly to the public internet.

## Service-to-port mapping

```text
WireGuard hub:      UDP <WG_PORT>
VNC display :1:     TCP 5901
VNC display :2:     TCP 5902
VNC display :N:     TCP 5900 + N
SSH:                TCP 22
```

## Naming convention

Use neutral labels:

```text
hub01
lab-server01
user01, user02, user03
student01, student02, student03
```

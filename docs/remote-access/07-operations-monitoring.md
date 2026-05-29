# 07 — Operations and Monitoring

## Hub checks

```bash
sudo wg show
sudo wg show all dump
sysctl net.ipv4.ip_forward
sudo firewall-cmd --list-ports
sudo firewall-cmd --direct --get-all-rules | grep FORWARD
systemctl is-active wg-quick@wg0
journalctl -u wg-quick@wg0 -n 100 --no-pager
```

Or run:

```bash
sudo bash scripts/hub-healthcheck.sh
```

## Lab server checks

```bash
sudo wg show
for n in $(seq 1 20); do systemctl is-active --quiet "vncserver@:${n}.service" || echo "DOWN :$n"; done
sudo ss -lntp '( sport >= 5901 and sport <= 5920 )'
sudo firewall-cmd --list-rich-rules | egrep '590|22' || true
```

Or run:

```bash
sudo bash scripts/lab-server-healthcheck.sh
```

## Quick path checks

From the hub:

```bash
ping -c2 <LAB_SERVER_VPN_IP>
nc -vz <LAB_SERVER_VPN_IP> 5901
```

From a client:

```bash
ping -c2 <VPN_HUB_IP>
ping -c2 <LAB_SERVER_VPN_IP>
nc -vz <LAB_SERVER_VPN_IP> 5901
```

## Who is connected

```bash
sudo wg show wg0
```

Compact table:

```bash
sudo wg show all dump | awk -F'	' -v now="$(date +%s)" '
NR>1 {age=now-$6; printf "%-22s %-14s age=%4ss  rx=%10s  tx=%10s
",$5,$4,age,$7,$8}'
```

## Routine cadence

```text
Daily:    check hub handshakes, lab server VNC ports, one client path test
Weekly:   review wg-quick journals, VNC logs, backup archives
Monthly:  confirm public exposure, key inventory, inactive peers, retained backups
```

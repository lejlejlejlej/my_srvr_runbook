# 08 — Backup and Recovery

## Backup scope

Hub:

```text
/etc/wireguard/
/home/<ADMIN_USER>/wg-profiles/
firewalld ports and direct rules
hub metadata notes
```

Lab server:

```text
/etc/wireguard/
/etc/tigervnc/
firewalld ports and rules
local service unit files if used
```

## Backup scripts

Run on the hub:

```bash
sudo bash scripts/backup-hub-config.sh
```

Run on the lab server:

```bash
sudo bash scripts/backup-lab-server-config.sh
```

Copy the resulting archive to controlled storage. Encrypt archives that contain keys or issued profiles.

## Hub recovery

1. Launch a replacement Linux VM.
2. Attach the same static public IP if possible.
3. Install WireGuard and firewalld.
4. Restore `/etc/wireguard`.
5. Restore forwarding and UDP firewall rule.
6. Start `wg-quick@wg0`.
7. Verify client handshakes.

Core commands:

```bash
sudo tar -xzf etc_wireguard.tgz -C /
sudo chown -R root:root /etc/wireguard
sudo chmod 700 /etc/wireguard
sudo find /etc/wireguard -type f -name '*private*' -exec chmod 600 {} \;
sudo systemctl enable --now wg-quick@wg0
```

## Lab server recovery

1. Install WireGuard, firewalld, TigerVNC packages.
2. Restore `/etc/wireguard`.
3. Restore `/etc/tigervnc`.
4. Start `wg-quick@wg0`.
5. Start VNC display units.
6. Verify from the hub, then from a client.

## Client profile incident

On the hub:

```bash
CLIENT_PUB='<CLIENT_PUBLIC_KEY>'
sudo wg set wg0 peer "$CLIENT_PUB" remove
sudo systemctl restart wg-quick@wg0
```

Remove the matching `[Peer]` block from `/etc/wireguard/wg0.conf`, then generate a replacement profile if needed.

## Decommission procedure

1. Revoke client peers.
2. Stop WireGuard on the hub and lab server.
3. Remove public cloud ingress rules.
4. Archive final configs if required.
5. Destroy generated keys, issued profiles, and unused backups according to local policy.

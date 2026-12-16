# WGDashboard runbook

**Source:** https://github.com/WGDashboard/WGDashboard (docs: https://docs.wgdashboard.dev)
**Trust:** `verified`, `official`. **Licence:** Apache-2.0.
**Upstream activity:** v4.3.4 (2026-10-26), last push 2026-12-10 (checked 2026-12-16).
**One line:** a web panel over the WireGuard and AmneziaWG configs already on the server.

- **Choose it** for many peers or several interfaces on one server, with traffic and date limits per peer.
- **Do not choose it** for customers inside Iran on a direct path. Plain WireGuard is usually blocked there. See section 7.
- Security: upstream asks public servers on v4.2.x or later to move to **v4.3.2 or newer**.

Basics of WireGuard itself: [wireguard.md](../tunnels/wireguard.md).

## 1. Facts

| Item | Value |
|---|---|
| Install | a git clone; everything runs from its `src/` directory |
| Control | `src/wgd.sh install, start, stop, restart, update, debug, os` |
| Service | `wg-dashboard.service`, made by hand from the template in `src/` |
| Settings | `src/wg-dashboard.ini` (secret), or in `CONFIGURATION_PATH` |
| Database | SQLite files in `src/db/`; PostgreSQL and MySQL are supported |
| Manages | `/etc/wireguard/*.conf`, `/etc/amnezia/amneziawg/*.conf` |
| Port | 10086 TCP |
| Docker | `ghcr.io/wgdashboard/wgdashboard`, volumes `/data`, `/etc/wireguard`, `/etc/amnezia/amneziawg` |

## 2. Install (reviewed)

```bash
git clone --branch v4.3.4 --depth 1 https://github.com/WGDashboard/WGDashboard.git /opt/WGDashboard
cd /opt/WGDashboard/src
less wgd.sh
chmod u+x wgd.sh && ./wgd.sh install
chmod 700 /etc/wireguard && chmod 600 /etc/wireguard/*.conf     # undo what the installer did
./wgd.sh start
```

`wgd.sh install` runs `chmod -R 755 /etc/wireguard/`, which makes **private keys readable by every local user**. The dashboard runs as root, so the tighter modes above are enough. Set them again after every update.

The first login is `admin` / `admin`. **Do not open port 10086 before the operator changes it.** Reach it with `ssh -L 10086:127.0.0.1:10086 root@SERVER` first. Then put it behind HTTPS, and turn on two-factor login.

## 3. Daily commands

| Task | Command | Impact |
|---|---|---|
| Status | `systemctl status wg-dashboard`, `wg show` | none |
| Restart the dashboard | `systemctl restart wg-dashboard` | Tunnels stay up |
| Restart an interface | `systemctl restart wg-quick@wg0` | Every peer drops for a moment |
| Add peers without a drop | `wg syncconf wg0 <(wg-quick strip wg0)` | none |

## 4. API

Turn API keys on in settings, then create one. Header: `wg-dashboard-apikey`. The key has full access and is written to the dashboard's log, so restrict who reads that.

```bash
B=https://wg.example.com
# operator writes /root/.wgd-auth, mode 600:  wg-dashboard-apikey: <KEY>
curl -sS -m 20 -H @/root/.wgd-auth "$B/api/getWireguardConfigurations"
curl -sS -m 20 -H @/root/.wgd-auth "$B/api/getWireguardConfigurationInfo?configurationName=wg0"
curl -sS -m 20 -H @/root/.wgd-auth -H 'Content-Type: application/json' \
  -X POST "$B/api/addPeers/wg0" -d '{"bulkAdd":true,"bulkAddAmount":1}'
curl -sS -m 20 -H @/root/.wgd-auth -H 'Content-Type: application/json' \
  -X POST "$B/api/restrictPeers/wg0" -d '{"peers":["PUBLIC_KEY"]}'
```

Also: `allowAccessPeers`, `deletePeers`, `resetPeerData`, `updatePeerSettings`, each with the config name at the end. The reply is `{status, message, data}`. HTTP 200 with `status: false` is a failure.

**Limits are jobs, not fields.** `POST /api/PeerScheduleJob` with:

| Field | Values |
|---|---|
| `Field` | `total_receive`, `total_sent`, `total_data` (in GB), or `date` |
| `Operator` | `lgt` (larger than), `lst` (less than), `eq`, `neq` |
| `Value` | number, or `YYYY-MM-DD HH:MM:SS` in **server local time** |
| `Action` | `restrict`, `delete`, `reset_total_data_usage` |

There is no "start at first use". Calling `addPeers` on a stopped interface **starts it**.

## 5. Backup, upgrade, rollback

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
systemctl stop wg-dashboard        # tunnels stay up; the panel is down for a minute
tar -czf "/root/backup/wgd-$TS.tgz" /etc/wireguard /etc/amnezia/amneziawg \
  /opt/WGDashboard/src/db /opt/WGDashboard/src/wg-dashboard.ini 2>/dev/null
git -C /opt/WGDashboard describe --tags > "/root/backup/wgd-version-$TS.txt"
systemctl start wg-dashboard
```

**Restore test:** same tag on a spare host, unpack, start. Do **not** bring up the same WireGuard keys while the real server is alive on the same endpoint name.

`./wgd.sh update` runs `git stash` and a forced pull, so local edits disappear. **Rollback:** stop, `git checkout OLD_TAG`, restore `db/` and the ini file, `./wgd.sh install`, start.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Panel does not start | Python version or missing venv | `./wgd.sh debug` | `./wgd.sh install` |
| Service fails | Placeholder paths left in the unit | `systemctl cat wg-dashboard` | Put real paths in |
| Config missing in the list | Wrong directory or rights | `ls -l /etc/wireguard` | Move the file there |
| Peer not limited | Job missing, or logged as failed | Job log on the peer | Create it again |
| Handshake, no internet | Forwarding or NAT off | `sysctl net.ipv4.ip_forward`, NAT rules | Add them to PostUp |
| No handshake | UDP blocked, wrong key or endpoint | `wg show`, `tcpdump -ni any udp port 51820` | [wireguard.md](../tunnels/wireguard.md) |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

WireGuard has a fixed handshake and is easy to block. It can work on one operator and fail on the next, or stop after a few minutes. Options: run it inside a relay tunnel, or use [AmneziaWG](amneziawg.md), which this panel also manages. Relays must forward **UDP**. Set the relay name as the peer endpoint. See [iran-filtering.md](../../references/iran-filtering.md).

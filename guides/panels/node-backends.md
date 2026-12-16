# Node programs for V2Board, Xboard and SSPanel

The program on each exit server that asks the panel for its inbound and its users, runs the core, and reports traffic. The panel is useless without it, and an abandoned one is a forgotten root process on every server.

Panels: [xboard-v2board.md](xboard-v2board.md), [sspanel-uim.md](sspanel-uim.md). PPanel has its own node, see [chinese-ecosystem.md](chinese-ecosystem.md#1-ppanel).

## 1. Which one

Checked 2026-12-16.

| Program | Source | State | Licence | Panels | Trust | Use |
|---|---|---|---|---|---|---|
| **v2node** | [wyx2685/v2node](https://github.com/wyx2685/v2node) | active, v0.4.8 (2026-12-10) | MPL-2.0 | wyx2685/v2board, Xboard accepts its type | `community` | first choice with wyx2685 |
| **Xboard-Node** | [cedar2025/Xboard-Node](https://github.com/cedar2025/Xboard-Node) | v1.13 (2026-04-19), no push since 2026-04-20 | README says MPL-2.0, no licence file | Xboard | `community` | Xboard with machine tokens. The bundled cores are from April |
| V2bX | [wyx2685/V2bX](https://github.com/wyx2685/V2bX) | **archived**, last push 2025-12-02, v0.4.0 (2025-09-20) | MPL-2.0 | V2Board family | `deprecated` | migrate to v2node |
| V2bX, original | [InazumaV/V2bX](https://github.com/InazumaV/V2bX) | **archived**, 2024-11-23 | MPL-2.0 | V2Board family | `deprecated` | no |
| XrayR | [XrayR-project/XrayR](https://github.com/XrayR-project/XrayR) | **gone**. Marked as abandoned, the repository was emptied on 2026-07-03 ("Clear all files"). Release and documentation repositories too | was MPL-2.0 | SSPanel, V2Board, others | `deprecated` | replace it |
| XrayR forks | [modusnyan/XrayR](https://github.com/modusnyan/XrayR) (last push 2026-07-15), [Mtoly/XrayRP](https://github.com/Mtoly/XrayRP) (2026-12-16), [HoshinoNeko/XrayR](https://github.com/HoshinoNeko/XrayR) (v0.9.8, 2026-12-11) | small, one person each | MPL-2.0 | same config | `unverified` | only as a bridge, after reading the diff |
| V2bX forks | [Shannon-x/V2bX](https://github.com/Shannon-x/V2bX) (2026-12-10) | small | MPL-2.0 | same config | `unverified` | same |

Old install scripts of XrayR point to files that no longer exist, or to the repository of somebody else who took over a name. **Do not run an XrayR one-liner from an old tutorial.** The core in an abandoned node program also misses the security fixes of Xray and sing-box of 2026.

## 2. What they share

- The panel pushes nothing. The node polls `config` and `user` (Xboard-Node also keeps a WebSocket) and posts traffic.
- When the panel is down, the node keeps serving the users it already knows. Nobody new can join, nobody gets blocked, and traffic that cannot be posted can be lost.
- A shared secret opens the user list with every uuid. Whoever reads `/etc/v2node/config.json` on one node can read all users of all nodes. Prefer machine tokens, and restrict `/api/v1/server/` and `/api/v2/server/` to node addresses in nginx.
- They run as root, open the ports the panel tells them, and update geo files from the network.
- Certificates: "file" mode with a certificate that you renew is easier to repair than the built-in ACME.

Panel side allow list, nginx. Impact: a node with a new address stays red until it is added. Rollback: remove the block and reload.

```nginx
location ~ ^/api/v[12]/server/ {
    allow 198.51.100.20;
    allow 198.51.100.21;
    deny all;
    access_log off;                 # the token is in the query
    proxy_pass http://127.0.0.1:7001;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
}
```

## 3. v2node

| Item | Value |
|---|---|
| Binary | `/usr/local/v2node/v2node`, started with `server` |
| Config | `/etc/v2node/config.json`, `geoip.dat`, `geosite.dat` in the same directory |
| Service | `v2node.service` (systemd) or OpenRC on Alpine |
| Menu | `/usr/bin/v2node`: `start`, `stop`, `restart`, `status`, `log`, `update [version]`, `generate` |
| Logs | `journalctl -u v2node` |
| Core | a modified Xray inside the binary. You cannot swap the core alone |

### Install (reviewed)

What the script does, read on 2026-12-16: installs packages, deletes `/usr/local/v2node`, downloads the latest release **without checking a hash**, writes the unit and the menu, and calls a counter at `api.v-50.me`. By hand it is six lines, and you control the version:

```bash
set -e; V=v0.4.8; cd "$(mktemp -d)"
curl -fsSLO "https://github.com/wyx2685/v2node/releases/download/$V/v2node-linux-64.zip"
curl -fsSLO "https://github.com/wyx2685/v2node/releases/download/$V/v2node-linux-64.zip.dgst"
sha256sum v2node-linux-64.zip; cat v2node-linux-64.zip.dgst      # compare by eye, also with the digest on the release page
unzip -q v2node-linux-64.zip -d pkg && ls pkg
install -d /usr/local/v2node && install -d -m 700 /etc/v2node
install -m 755 pkg/v2node /usr/local/v2node/v2node
install -m 644 pkg/geoip.dat pkg/geosite.dat /etc/v2node/
```

`/etc/v2node/config.json`, mode 600:

```json
{
  "Log": { "Level": "warning", "Output": "", "Access": "none" },
  "Nodes": [
    {
      "ApiHost": "https://panel.example.com",
      "NodeID": 1,
      "ApiKey": "REPLACE_WITH_SERVER_TOKEN",
      "Timeout": 15
    }
  ]
}
```

`/etc/systemd/system/v2node.service`:

```ini
[Unit]
Description=v2node
After=network-online.target
Wants=network-online.target

[Service]
WorkingDirectory=/usr/local/v2node/
ExecStart=/usr/local/v2node/v2node server
Restart=always
RestartSec=10
LimitNOFILE=1048576
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
```

```bash
chmod 600 /etc/v2node/config.json
systemctl daemon-reload && systemctl enable --now v2node && journalctl -u v2node -n 30 --no-pager
ss -Hltnup | grep v2node
```

Several nodes on one server: more objects in `Nodes`. The program watches the file and reloads. A broken file stops **all** nodes on that host, so check it first with `jq . /etc/v2node/config.json`.

## 4. Xboard-Node

| Item | Value |
|---|---|
| Binaries | `/usr/local/bin/xboard-node`, `/usr/local/bin/xbctl` |
| Config | `/etc/xboard-node/config.yml`, secrets in `/etc/xboard-node/credentials.env` |
| Service | `xboard-node.service` |
| Health | `http://127.0.0.1:65530/healthz` |
| Cores | sing-box (default) or Xray, chosen by `kernel.type` |
| Modes | **node** (one node id, shared token) or **machine** (the panel decides which nodes this server runs, own token) |

### Install (reviewed)

The installer keeps a backup of the previous state and rolls back when the health check fails. It does not check hashes. Read it, then run it with a machine token from the panel:

```bash
curl -fsSLo /root/xbnode-install.sh https://raw.githubusercontent.com/cedar2025/xboard-node/dev/install.sh
less /root/xbnode-install.sh
read -rsp 'machine token: ' TOK; echo
bash /root/xbnode-install.sh --mode machine --panel https://panel.example.com --token "$TOK" --machine-id 1
xbctl status && curl -fsS http://127.0.0.1:65530/healthz
```

The token is visible in the process list while the script runs. On a shared host write the config by hand.

Minimal `/etc/xboard-node/config.yml`:

```yaml
kernel:
  type: "singbox"
log:
  level: "info"
instances:
  - panel:
      url: "https://panel.example.com"
    machine:
      machine_id: 1
      token: "REPLACE_WITH_MACHINE_TOKEN"
```

## 5. Daily commands

| Task | v2node | Xboard-Node | Impact and rollback |
|---|---|---|---|
| State | `systemctl status v2node` | `xbctl status`, `xbctl list` | none |
| Logs | `journalctl -u v2node -f` | `journalctl -u xboard-node -f` | none |
| Restart | `systemctl restart v2node` | `xbctl service restart` | cuts every user on this server for some seconds |
| Add a node | edit the file | `xbctl bind add-node --panel URL --token TOKEN --node-id 2` | restart of the instance |
| Who listens | `ss -Hltnup` | `ss -Hltnup` | none |

## 6. Backup, upgrade, rollback

Only the config matters, users live in the panel.

```bash
umask 077; D=/root/backup/node-$(date +%F-%H%M); mkdir -p "$D"
cp -a /etc/v2node /usr/local/v2node "$D/"; ls "$D"
```

Upgrade one server first, at a quiet hour (the REALITY test of November 2026 in [sspanel-uim.md](sspanel-uim.md#4-node-side) shows why): stop, replace the binary, start, test with the clients your customers use, wait a day, then the rest. Impact: some seconds offline, and possibly **clients that the new core refuses** (minimum client version of REALITY, removed options). Rollback: copy the old binary back and restart.

Do not enable automatic updates of node programs. One bad release would hit every location at once.

## 7. Replace XrayR or V2bX

Old paths: XrayR `/etc/XrayR/config.yml`, unit `XrayR`. V2bX `/etc/V2bX/config.json`, binary `/usr/local/V2bX/V2bX`, unit `V2bX`.

1. Check which panel it serves: `grep -E 'PanelType|ApiHost' /etc/XrayR/config.yml`. Do not print `ApiKey`.
2. **SSPanel**: there is no maintained drop-in of the same size. See the backend table in [sspanel-uim.md](sspanel-uim.md#4-node-side).
3. **V2Board family**: install v2node next to it, not started. In the panel make a second node with the same settings on a spare port, put the new id in the config, start, test 20 times.
4. Move the real node: stop the old unit, set the old node id in v2node, start. Impact: about 10 seconds offline for that server.
5. Features that do not carry over: local `rulelist`, `route.json`, custom outbounds, Redis device limit. Rebuild them in the routes of the panel.
6. Keep the old directory for a week, with the unit disabled: `systemctl disable XrayR`. Rollback: stop v2node, start the old unit.

## 8. Security

| Point | Detail |
|---|---|
| History | no CVE was found in NVD for v2node, V2bX, Xboard-Node or XrayR on 2026-12-16. That is missing review, not proof. The cores inside have their own advisories |
| Token leak | treat a lost node as a leak of the user list: rotate `server_token` on the panel and all nodes, or revoke the machine |
| Mail ports | block outgoing 25, 465 and 587 on the exit, or your range lands on abuse lists |
| Private ranges | block user traffic to private addresses and to the metadata address of the cloud |
| Return to China | add the rule of [china-filtering.md](../../references/china-filtering.md#5-choose-today) |

## 9. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Panel shows the node offline | panel not reachable, token, clock | `curl -I https://panel.example.com`, `timedatectl` | DNS or firewall, NTP |
| `address already in use` | two nodes with one port, or the old program still runs | `ss -Hltnup` | stop the old one |
| Node online, customers cannot connect | port closed, wrong SNI or key after a panel change | test from another host | open the port, customers must update the subscription |
| New customers fail, old ones work | user list not refreshed | log lines with `user` | restart. Then look for timeouts of the panel |
| Device limit counts a relay as one customer | all users arrive from the relay address | `alive` data | PROXY protocol from relay to node, on both sides at the same moment |
| Certificate error | ACME on port 80 blocked, or DNS mode keys expired | log | file mode |
| Memory grows until it is killed | old version, many UDP sessions | `journalctl -k \| grep -i oom` | update, limit, bigger server |
| Program starts, no port opens | protocol unknown to this version | log | newer program, or another protocol |

## 10. Use from China

Nodes are the part that gets blocked. Give each server a second inbound of another family, one TCP and one UDP, and use a host name per server so that a new address needs no new subscription. When a node is blocked follow [the procedure](../../references/china-filtering.md#4-diagnostic-procedure-vantage-points-inside-the-mainland) before you change anything. A node behind an entry in the mainland listens only for the entry: see [china-relays.md](../tunnels/china-relays.md).

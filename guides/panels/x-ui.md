# x-ui family: alireza0/x-ui, TX-UI, X-Panel and the old x-ui

**Scope:** panels that descend from the original x-ui and are **not** [3x-ui](3x-ui.md).
**Checked:** 2026-12-16.

| Project | Trust | Licence | Activity | Use it? |
|---|---|---|---|---|
| [alireza0/x-ui](https://github.com/alireza0/x-ui) | `official`, `community` | GPL-3.0 | v1.16.0 (2026-12-04) | Yes, for one server with one admin |
| [Incognito-Coder/tx-ui](https://github.com/Incognito-Coder/tx-ui) (old name AghayeCoder/tx-ui) | `community` | GPL-3.0 | v0.9.9 (2026-11-29) | Only where it is already in use |
| [xeefei/X-Panel](https://github.com/xeefei/X-Panel) (old name xeefei/3x-ui) | `community`, `unverified` | see repo | push 2026-12-05 | Not reviewed here |
| [vaxilu/x-ui](https://github.com/vaxilu/x-ui) | `deprecated` | GPL-3.0 | unmaintained, last push 2024-08-19 | No. Migrate away |
| [FranzKafkaYu/x-ui](https://github.com/FranzKafkaYu/x-ui) | `deprecated` | GPL-3.0 | archived, last push 2024-11-13 | No. Migrate away |
| [sing-web/x-ui](https://github.com/sing-web/x-ui), [MrCenTury/xXx-UI](https://github.com/MrCenTury/xXx-UI) | `deprecated` | see repo | unmaintained, 2024-05-29 and 2023-07-28 | No |

## 1. Which one is on this server?

They all use the service name `x-ui`, the directory `/usr/local/x-ui` and the database `/etc/x-ui/x-ui.db`. Two of them cannot run on one host, and installing one over another damages the database.

```bash
/usr/local/x-ui/x-ui -v
grep -m3 -oE 'github.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' /usr/bin/x-ui | sort -u
ls -l /etc/x-ui /etc/default/x-ui 2>/dev/null
sqlite3 -readonly /etc/x-ui/x-ui.db '.tables'
```

The GitHub name inside `/usr/bin/x-ui` is the most reliable sign.

| | 3x-ui v3 | alireza0/x-ui | TX-UI | vaxilu |
|---|---|---|---|---|
| Default panel port | 2053, random on install | 54321 | 2053 | 54321 |
| Subscription port | 2096 | 2096, path `/sub/` | 2096 | none |
| API base | `/panel/api` | `/xui/API` | `/panel/api` | none worth using |
| Extra env file | `/etc/default/x-ui` | none | `/etc/x-ui/x-ui.env` | none |

## 2. alireza0/x-ui facts

| Item | Value |
|---|---|
| Install dir | `/usr/local/x-ui` |
| Database | `/etc/x-ui/x-ui.db` |
| Service, CLI | `x-ui`, `/usr/bin/x-ui` |
| Ports | panel 54321, subscription 2096 at `/sub/` |
| Docker | `alireza7/x-ui` |
| Model | one server, one admin, clients inside inbounds |

## 3. Install (reviewed)

```bash
VER=v1.16.0
curl -fsSLo /root/x-ui-install.sh "https://raw.githubusercontent.com/alireza0/x-ui/${VER}/install.sh"
less /root/x-ui-install.sh
bash /root/x-ui-install.sh "$VER"
```

The operator types the login. Variables for unattended use: `XUI_NONINTERACTIVE`, `XUI_PANEL_PORT`, `XUI_WEB_BASE_PATH`. The IP limit feature needs `nftables`.

After install: change the port, set a long web path (default is `/`), set a certificate, and firewall the panel port.

## 4. Daily commands

```bash
systemctl status x-ui --no-pager
journalctl -u x-ui -n 200 --no-pager
x-ui settings          # sensitive output
x-ui restart           # impact: users may drop for seconds
x-ui restart-xray      # impact: every connection drops
```

## 5. API

**alireza0/x-ui:** log in with `POST /login` and keep the cookie. Base is `/xui/API`. In-panel docs are at `/xui/api`.

```bash
B='https://panel.example.com:8443/BASEPATH'
# /root/.xui-login is mode 600 and holds: username=...&password=...
curl -sS -c /root/.xui-cookie --data @/root/.xui-login "$B/login"
curl -sS -b /root/.xui-cookie "$B/xui/API/inbounds/"
curl -sS -b /root/.xui-cookie "$B/xui/API/inbounds/getClientTraffics/u1001"
curl -sS -b /root/.xui-cookie -X POST "$B/xui/API/inbounds/onlines"
```

Writes: `POST /inbounds/addClient`, `/inbounds/updateClient/:clientId`, `/inbounds/:id/delClient/:clientId`, `/inbounds/:id/resetClientTraffic/:email`. The body carries `id` and `settings`, where `settings` is a JSON string with `clients[]`.

**TX-UI:** base `/panel/api`, session cookie named `tx-ui`, two-factor field `loginSecret`, docs at `BASEPATH/panel/docs`. An unauthenticated call returns 404.

Units in both: `totalGB` is **bytes**, `expiryTime` is **milliseconds**, 0 means none. In alireza0/x-ui a negative `expiryTime` is a duration in ms that starts at first use, as in 3x-ui.

## 6. Backup, upgrade, rollback

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
sqlite3 /etc/x-ui/x-ui.db ".backup '/root/backup/x-ui-$TS.db'"
sqlite3 "/root/backup/x-ui-$TS.db" 'PRAGMA integrity_check;'
cp -a /usr/bin/x-ui "/root/backup/x-ui-cli-$TS"
```

Upgrade: run the reviewed installer with an explicit tag. Rollback: stop the service, install the previous tag, stop again, copy the database back, start. Test the restore on a spare host first.

**Do not** run the 3x-ui installer on a server with another x-ui to "upgrade" it. Upstream 3x-ui says importing an old x-ui database is not supported. See the migration section in [README.md](README.md#4-migration-paths).

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Bot for 3x-ui gets 404 | Different base: `/xui/API` against `/panel/api` | Section 1 | Use the right client |
| `x-ui update` changed the product | The script came from another fork | `grep github /usr/bin/x-ui` | Restore the backup and reinstall the right fork |
| Panel opens for anyone at port 54321 | Old vaxilu install with weak login | Firewall, login history | Close the port now, have the operator change the login, plan a migration |
| Clients exist, no subscription | vaxilu has no subscription server | Section 1 | Migrate |
| IP limit does nothing | `nftables` missing | `nft list ruleset` | Install it |

Treat an old x-ui exposed to the internet as possibly compromised. Follow [incident-response.md](../security/incident-response.md) before you copy its data to a new server.

## 8. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Same shape as [3x-ui](3x-ui.md#9-use-from-a-filtered-country): the panel on the foreign exit, two or more relays in Iran, relay names in the links, and downloads done on the exit and copied in.

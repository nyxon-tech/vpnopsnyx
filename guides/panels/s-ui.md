# S-UI runbook

**Source:** https://github.com/alireza0/s-ui (API and object docs in its wiki)
**Trust:** `verified`, `official`. **Licence:** GPL-3.0.
**Upstream activity:** v1.6.11 (2026-12-12), last push the same day (checked 2026-12-16).
**One line:** a single-server panel for sing-box, from the author of [x-ui](x-ui.md).

- **Choose it** when you need sing-box protocols on one server: Hysteria2, TUIC, AnyTLS, ShadowTLS, WireGuard, next to VLESS and Trojan.
- **Do not choose it** for several servers. It has no nodes. Each server is its own panel.
- It is not x-ui with another skin. The core, database and API are different.

Related: [API and restore evidence](../../docs/api-restore-validation.md), [panels reference](../../references/panels.md).

## 1. Facts

| Item | Value |
|---|---|
| Install dir | `/usr/local/s-ui` (binary `sui`) |
| Database | `/usr/local/s-ui/db/s-ui.db`, folder set by `SUI_DB_FOLDER` |
| Service, CLI | `s-ui`, `/usr/bin/s-ui` |
| Core | sing-box is **inside** the binary. Old versions ran a separate `sing-box` service |
| Panel | port 2095, path `/app/` |
| Subscription | port 2096, path `/sub/` |
| Logs | `journalctl -u s-ui`; Alpine: `/var/log/s-ui.log` |
| Docker | `alireza7/s-ui`, volumes `/app/db` and `/root/cert` |

## 2. Install (reviewed)

```bash
VER=v1.6.11
curl -fsSLo /root/s-ui-install.sh "https://raw.githubusercontent.com/alireza0/s-ui/${VER}/install.sh"
less /root/s-ui-install.sh
bash /root/s-ui-install.sh "$VER"
```

The operator types the login. First-run hardening:

1. **The Docker image starts with `admin` / `admin`.** Change it before port 2095 is reachable.
2. Change the panel port and path. Keep 2095 off the internet, or on an allow list.
3. Set a certificate for the panel and one for the subscription server.
4. Create an API token per bot on the Admin page. It is shown once.

## 3. Daily commands

```bash
systemctl status s-ui --no-pager
journalctl -u s-ui -n 200 --no-pager
/usr/local/s-ui/sui healthcheck
/usr/local/s-ui/sui setting -show     # sensitive output
/usr/local/s-ui/sui uri               # panel address
```

| Task | Command | Impact and rollback |
|---|---|---|
| Restart | `s-ui restart` | Panel **and core** are one process. Everyone drops for seconds |
| Change port or path | `sui setting -port N -path /x/` then restart | Update bots and bookmarks. Roll back with the old values |
| Clear a bad certificate | `sui setting -clearCert` then restart | Panel goes back to HTTP. Use an SSH tunnel until it is fixed |
| Reset login | `sui admin -reset` | Goes back to a default login. The operator changes it at once |
| Menu | `s-ui` | none |

**Maintenance mode** keeps the core down. Without it a watchdog starts the core again after you stop it.

## 4. API

Use `/app/apiv2/ACTION` with a `Token:` header. `/app/api` is for the browser (cookie, same origin) and is not for bots.

```bash
B=https://panel.example.com:2095/app/apiv2
# operator writes /root/.sui-auth, mode 600:  Token: <TOKEN>
curl -sS -m 20 -H @/root/.sui-auth "$B/status?r=cpu,mem,net,sys,sbd"
curl -sS -m 20 -H @/root/.sui-auth "$B/inbounds"
curl -sS -m 20 -H @/root/.sui-auth "$B/clients?id=7"
curl -sS -m 20 -H @/root/.sui-auth "$B/onlines"
curl -sS -m 20 -H @/root/.sui-auth "$B/logs?c=100&l=warning"
curl -sS -m 30 -H @/root/.sui-auth -X POST "$B/save" \
  --data-urlencode object=clients --data-urlencode action=new \
  --data-urlencode data@/root/client-u1001.json
```

Write the client file from a working one: read an existing client with `clients?id=`, copy its shape, change the name and make new credentials.

| Client field | Meaning |
|---|---|
| `name` | Also the subscription id. **Renaming breaks the customer's link** |
| `inbounds` | List of inbound ids |
| `volume` | **Bytes**. 0 is unlimited |
| `expiry` | Unix **seconds**. 0 is none |
| `up`, `down` | Used bytes |
| `delayStart` with `resetDays` | Start at first use. On the first traffic the expiry becomes now plus `resetDays` **days** (with `autoReset` off) |
| `autoReset`, `resetDays`, `nextReset` | Periodic quota reset |
| `config` | Credentials per protocol. **You must supply them**, the API does not generate them |

Traps:

- Failures return HTTP 200 with `"success": false`. Test the field, not the status.
- `action=edit` needs the **full** object. A partial one wipes the fields you left out. Read, change, write.
- `POST resetTraffic` resets **every** client. For one client, edit `up` and `down` to 0.
- `POST importdb` replaces the whole database.
- `POST restartSb` drops all users.

Subscriptions: `https://sub.example.com:2096/sub/NAME`, with `?format=json` (sing-box) or `?format=clash`. A disabled client gets `400 Error!`, which users report as "link broken".

## 5. Backup, restore test, upgrade, rollback

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
/usr/local/s-ui/sui backup -output "/root/backup/s-ui-$TS.db"
sqlite3 "/root/backup/s-ui-$TS.db" 'PRAGMA integrity_check;'
/usr/local/s-ui/sui -v > "/root/backup/s-ui-version-$TS.txt"
tar -czf "/root/backup/s-ui-cert-$TS.tgz" /root/cert 2>/dev/null
```

`-exclude changes,stats` makes a smaller file. Over the API use `getdb`.

**Restore test:** same version on a spare host, `systemctl stop s-ui`, copy the file to `/usr/local/s-ui/db/s-ui.db` (mode 600), delete any `-wal` and `-shm` files next to it, start, then check clients, inbounds, one subscription and a real connection.

**Upgrade** (impact: core restarts, everyone drops for seconds): run the reviewed installer with an explicit tag. The database migrates forward. sing-box removes old config fields between versions, so open every inbound afterwards.

**Rollback:** stop, install the previous tag, stop again, put the old database back, start.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Panel up, no proxy | Core did not start: bad inbound or port clash | `status?r=sbd`, `journalctl -u s-ui`, `ss -lntup` | Disable the last change |
| Core keeps coming back after a stop | Watchdog | | Turn on maintenance mode |
| Service `sing-box` not found | Old guide. The core is embedded now | `sui -v` | Manage `s-ui` only |
| User says `400 Error!` | Client disabled, expired or out of traffic | `clients?id=` | Renew |
| Client lost its settings after a bot edit | Partial object on `edit` | `changes` action | Restore the client from backup |
| Panel unreachable after a certificate change | Wrong path or expired file | `sui setting -show` | `-clearCert`, then restart |
| Bot gets a login page or an error on `/api` | Cookie API used | URL | Use `/apiv2` with `Token:` |
| Hysteria2 or TUIC works for a minute, then dies | UDP limits on the path | Long test, not an echo | [iran-filtering.md](../../references/iran-filtering.md#1-signature-table) |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Run it on the foreign exit and put two or more relays in front. TCP protocols (VLESS with Reality, Trojan, AnyTLS) survive relays better than QUIC ones.
- Relays carry one exit each, because there are no nodes. Several exits means several panels and several subscription links, or a bot that merges them.
- Serve port 2096 through a relay or CDN name that opens in Iran.
- Download releases abroad and copy them in. Container images: `docker save` and `docker load`.

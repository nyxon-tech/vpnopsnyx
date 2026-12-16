# Marzban runbook

**Source:** https://github.com/Gozargah/Marzban (scripts: https://github.com/Gozargah/Marzban-scripts)
**Trust:** `verified`, `official`. **Licence:** AGPL-3.0.
**Upstream activity:** last **stable** release v0.8.4 (2025-01-09). Later 1.0.0 beta images exist. Last push 2026-11-02 (checked 2026-12-16).
**One line:** a central Xray panel with remote nodes and a REST API that many bots already speak.

- **Choose it** only to keep an existing install running, or when a bot supports nothing else.
- **For a new panel** look first at [PasarGuard](pasarguard.md), its active fork, or [Remnawave](remnawave.md). Stable Marzban has had no release for almost two years, so security fixes are your own problem.

Related: [panel setup checklist](../../references/panels.md), [API and restore evidence](../../docs/api-restore-validation.md).

## 1. Facts

| Item | Value |
|---|---|
| App dir | `/opt/marzban` (`.env`, `docker-compose.yml`, `backup/`) |
| Data dir | `/var/lib/marzban` (`db.sqlite3`, `xray_config.json`, `certs/`, `templates/`, `mysql/`) |
| CLI | `/usr/local/bin/marzban` |
| Container | image `gozargah/marzban`, host network |
| Port | 8000, dashboard at `/dashboard/` |
| Database | SQLite by default; MySQL or MariaDB containers bound to 127.0.0.1 |
| Logs | `marzban logs`, or `docker compose -f /opt/marzban/docker-compose.yml logs` |
| Node dir | `/opt/marzban-node`, data `/var/lib/marzban-node` (`cert.pem`) |
| Node ports | service 62050, Xray API 62051 |

The master runs Xray itself. Restarting the panel container also drops users who connect to the master.

## 2. Install (reviewed)

The script has no tags. Read the copy you run, keep it, and pin the panel version.

```bash
curl -fsSLo /root/marzban.sh https://raw.githubusercontent.com/Gozargah/Marzban-scripts/master/marzban.sh
less /root/marzban.sh
bash /root/marzban.sh install --database mariadb --version v0.8.4
```

The operator then creates the admin and types the password:

```bash
marzban cli admin create --sudo
```

First-run hardening:

1. The dashboard only answers over TLS, or on localhost through `ssh -L 8000:localhost:8000 root@SERVER`. Set `UVICORN_SSL_CERTFILE` and `UVICORN_SSL_KEYFILE`, or use a reverse proxy.
2. Set `XRAY_SUBSCRIPTION_URL_PREFIX` to the public subscription address. If it is empty, `subscription_url` in the API is a relative path and bots send broken links.
3. Keep `/docs` off in production (`DOCS` unset). Turn it on for a test and off again.
4. Pin the image: change `gozargah/marzban:latest` to `gozargah/marzban:v0.8.4` in the Compose file.
5. Create a separate admin for each bot.

## 3. Daily commands

| Task | Command | Impact and rollback |
|---|---|---|
| Status | `marzban status` | none |
| Logs | `marzban logs` | none |
| Restart | `marzban restart` | Xray on the master restarts. Users on it reconnect |
| Edit env | `marzban edit-env` | Needs a restart. Keep a copy of `.env` first |
| Edit Compose | `marzban edit` | Same |
| Change Xray core | `marzban core-update` | Master users drop. Roll back by choosing the old version |
| Backup | `marzban backup` | Read the trap in section 5 |

Node commands: `marzban-node status`, `logs`, `restart`, `core-update`.

## 4. API

```bash
B=https://panel.example.com
# /root/.mz-login, mode 600: username=...&password=...
curl -sS -m 20 -X POST "$B/api/admin/token" --data @/root/.mz-login
# operator stores the token in /root/.mz-auth as: Authorization: Bearer <TOKEN>

curl -sS -m 20 -H @/root/.mz-auth "$B/api/inbounds"
curl -sS -m 20 -H @/root/.mz-auth "$B/api/user/u1001"
curl -sS -m 20 -H @/root/.mz-auth -H 'Content-Type: application/json' -X POST "$B/api/user" -d '{
  "username":"u1001",
  "proxies":{"vless":{"flow":"xtls-rprx-vision"}},
  "inbounds":{"vless":["VLESS_REALITY_DE"]},
  "data_limit":53687091200,
  "status":"on_hold","on_hold_expire_duration":2592000}'
curl -sS -m 20 -H @/root/.mz-auth -H 'Content-Type: application/json' -X PUT "$B/api/user/u1001" -d '{"expire":1798761600}'
curl -sS -m 20 -H @/root/.mz-auth -X POST "$B/api/user/u1001/reset"
curl -sS -m 20 -H @/root/.mz-auth -X POST "$B/api/user/u1001/revoke_sub"
curl -sS -m 20 -H @/root/.mz-auth "$B/api/nodes"
curl -sS -m 20 -H @/root/.mz-auth -X POST "$B/api/node/1/reconnect"
```

| Field | Meaning |
|---|---|
| `expire` | Unix **seconds**. 0 or null is no expiry |
| `data_limit` | **Bytes**, as a number. 0 is unlimited |
| `on_hold_expire_duration` | **Seconds**, starts at first connection, needs `status: on_hold` |
| `proxies` | Required. One entry per protocol |
| `inbounds` | Tags per protocol. Left out means **every** inbound of that protocol |
| `username` | 3 to 32 characters |

Traps:

- `on_hold` together with `expire` returns 422.
- An unknown tag fails with `Inbound X doesn't exist`. Read `/api/inbounds` first.
- The token lives 1440 minutes by default (`JWT_ACCESS_TOKEN_EXPIRE_MINUTES`). Cache it. On 401 log in once more, then stop.
- `POST /api/core/restart` drops users. `PUT /api/core/config` replaces the whole Xray config.
- On renew, set the new expiry first and reset usage second, so a failure in between does not cut the user.

## 5. Backup, restore test, upgrade, rollback

**Trap:** `marzban backup` deletes `/opt/marzban/backup` before it starts, so only the newest archive exists. It can also end without a clear error. Read `/var/log/marzban_backup_error.log`, then copy the archive away.

```bash
marzban backup
cat /var/log/marzban_backup_error.log
ls -l /opt/marzban/backup/
install -d -m 700 /root/backup && cp -a /opt/marzban/backup/*.tar.gz /root/backup/
tar -tzf /root/backup/backup_TIMESTAMP.tar.gz | head
```

The archive holds the dump (`db_backup.sql` or `db_backup.sqlite`), `.env`, the Compose file and the data directory. For SQLite the script uses a plain `cp`, which can catch a half-written file. This is safer:

```bash
sqlite3 /var/lib/marzban/db.sqlite3 ".backup '/root/backup/marzban.sqlite3'"
sqlite3 /root/backup/marzban.sqlite3 'PRAGMA integrity_check;'
```

**There is no restore command.** Practise the manual one on a spare host with no DNS pointing to it:

1. Install the same version and engine. Run `marzban down`.
2. Put `.env`, `docker-compose.yml` and the data directory back.
3. SQLite: copy the file to `/var/lib/marzban/db.sqlite3`. MySQL or MariaDB: start only the database container and import the dump into the `marzban` database.
4. Run `marzban up`. Check user count, one user's quota and expiry, one subscription, and one real connection.

**Upgrade** (impact: pull, down, up; master users drop until it is back): change the image tag in the Compose file, then `marzban restart`. Avoid `marzban update` with `latest`.

**Rollback:** `marzban down`, old image tag, old database copy, `marzban up`. The database copy matters because a new version may have migrated it.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Dashboard works on localhost only | No TLS configured | `.env`, `marzban logs` | Set the certificate or use a proxy |
| Container restarts in a loop | Bad `xray_config.json` or database not ready | `marzban logs`, `docker ps -a` | Restore the last config; start the database first |
| Node stuck on "connecting" | Port 62050 or 62051 closed, or the certificate was replaced | `nc -vz NODE 62050` from the panel; compare `cert.pem` | Open the ports to the panel only; load the panel's certificate again |
| Node shows "error" after a panel move | The new panel has a new client certificate | Node logs | Copy the certificate from the new panel's node dialog |
| Users gone after an upgrade | Wrong database path or an empty new database | `SQLALCHEMY_DATABASE_URL` name in `.env`, file size | Roll back |
| Bot sends `/sub/...` without a host | URL prefix is empty | `XRAY_SUBSCRIPTION_URL_PREFIX` | Set it and restart |
| Subscription opens but is empty | No host entries for the inbound, or the user is not active | `GET /api/user/NAME` | Add hosts, renew the user |
| Node connected, no traffic | Firewall or filtered path on the inbound port | Test with a real client from Iran | [iran-filtering.md](../../references/iran-filtering.md) |
| `database is locked` | SQLite under load | Logs | Move to MariaDB in a planned window |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- The panel and nodes sit abroad. Users reach nodes through relays. Put the relay's name in the host settings, not the node's IP.
- If the panel sits inside Iran and the nodes outside, the panel must open 62050 and 62051 outwards. These links can be throttled. A panel abroad is simpler.
- `docker pull` from Docker Hub often fails from Iran. Pull abroad, `docker save`, copy, `docker load`.
- The subscription domain must open in Iran. See [panels.md section 12](../../references/panels.md#12-panel-and-subscription-domain-paths-relays-bots-quotas).

## 8. Leaving Marzban

| To | Tool | Note |
|---|---|---|
| PasarGuard | Official in-place guide | Keeps the database. Nodes must be reinstalled. See [pasarguard.md](pasarguard.md#8-migrate-from-marzban) |
| Remnawave | [remnawave/migrate](https://github.com/remnawave/migrate) | Copies users over the API. See [remnawave.md](remnawave.md#8-migrate-in) |
| Rebecca | Script in the Rebecca repo | See [rebecca.md](rebecca.md) |
| Marzneshin | [erfjab/migration](https://github.com/erfjab/migration) | `deprecated`, archived 2025-02-23 |

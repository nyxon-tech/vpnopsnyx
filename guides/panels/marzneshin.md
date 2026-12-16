# Marzneshin runbook

**Source:** https://github.com/marzneshin/marzneshin (node: https://github.com/marzneshin/marznode)
**Trust:** `verified`, `official`. **Licence:** AGPL-3.0. The marznode repo states no licence.
**Upstream activity:** v0.7.4 (2025-07-12), last push 2025-10-04. No commits for 14 months, so treat it as slow or stalled (checked 2026-12-16).
**One line:** a Marzban-style panel where users get "services" and each node can run Xray, Hysteria2 and sing-box side by side.

- **Choose it** to keep an existing install running, or when you need services plus several cores on one node.
- **For a new panel** prefer an active project: [PasarGuard](pasarguard.md) or [Remnawave](remnawave.md).
- The API looks like Marzban's but is **not** compatible. Paths are plural (`/api/admins/token`, `/api/users`) and expiry works differently.

Related: [panel setup checklist](../../references/panels.md), [API and restore evidence](../../docs/api-restore-validation.md).

## 1. Facts

| Item | Value |
|---|---|
| Config dir | `/etc/opt/marzneshin` (`.env`, `docker-compose.yml`) |
| Panel data | `/var/lib/marzneshin` |
| Node data | `/var/lib/marznode` (`xray_config.json`, `client.pem`) |
| CLI | `/usr/local/bin/marzneshin` |
| Images | `dawsh/marzneshin`, `dawsh/marznode`, host network |
| Panel port | 8000, dashboard at `/dashboard/` |
| Node port | 53042 (gRPC) |
| Database | SQLite, MySQL or MariaDB, bound to 127.0.0.1 |
| Logs | `marzneshin logs` |

The model: a **node** has one or more **backends** (`xray`, `hysteria2`, `sing-box`). Backends have **inbounds**. A **service** groups inbounds. A user gets services.

## 2. Install (reviewed)

```bash
curl -fsSLo /root/marzneshin.sh https://raw.githubusercontent.com/marzneshin/Marzneshin/master/script.sh
less /root/marzneshin.sh
bash /root/marzneshin.sh install --database mariadb
marzneshin cli admin create --sudo       # the operator types the password
```

The script has no version flag and uses `latest`. After the install set `dawsh/marzneshin:v0.7.4` in `/etc/opt/marzneshin/docker-compose.yml`, and pin marznode to the digest you run now.

First-run hardening:

1. **Change the database root password.** The MySQL and MariaDB Compose files from the installer ship with one fixed, publicly known password. It is bound to localhost, but any process on the host can use it. Editing the Compose file alone does nothing, because `MARIADB_ROOT_PASSWORD` is only read when the data directory is created. The operator changes it inside the database (`ALTER USER`), then in `SQLALCHEMY_DATABASE_URL` in the Compose file, then runs `marzneshin restart` (local node users drop).
2. Put the dashboard behind TLS. Firewall port 8000.
3. Keep `DOCS` off in production.
4. Allow port 53042 on each node from the panel address only.

## 3. Daily commands

| Task | Command | Impact and rollback |
|---|---|---|
| Status, logs | `marzneshin status`, `marzneshin logs` | none |
| Restart | `marzneshin restart` | Restarts the panel **and the local marznode**. Users on the local node drop |
| Stop, start | `marzneshin down`, `up` | Same |
| Update | `marzneshin update` | Pulls the tags in the Compose file. Back up first |
| Node inventory | API `GET /api/nodes` | none |

## 4. Add a remote node

1. In the panel open Nodes and copy the certificate (also `GET /api/nodes/settings`).
2. On the node save it as `/var/lib/marznode/client.pem`.
3. Run marznode with `SERVICE_PORT=53042`, `SSL_CLIENT_CERT_FILE=/var/lib/marznode/client.pem`, and `INSECURE=False`. Only the local node may run with `INSECURE=True` on 127.0.0.1.
4. Add the node in the panel with its address and port. It should turn healthy within seconds.
5. Attach its inbounds to a service. Without this, no user sees the node.

## 5. API

```bash
B=https://panel.example.com
# /root/.mzn-login, mode 600: username=...&password=...
curl -sS -m 20 -X POST "$B/api/admins/token" --data @/root/.mzn-login
# operator stores it in /root/.mzn-auth as: Authorization: Bearer <TOKEN>

curl -sS -m 20 -H @/root/.mzn-auth "$B/api/services"
curl -sS -m 20 -H @/root/.mzn-auth "$B/api/users/u1001"
curl -sS -m 20 -H @/root/.mzn-auth -H 'Content-Type: application/json' -X POST "$B/api/users" -d '{
  "username":"u1001","service_ids":[1],
  "expire_strategy":"start_on_first_use","usage_duration":2592000,
  "data_limit":53687091200}'
curl -sS -m 20 -H @/root/.mzn-auth -H 'Content-Type: application/json' -X PUT "$B/api/users/u1001" \
  -d '{"username":"u1001","expire_strategy":"fixed_date","expire_date":"2027-01-31T00:00:00"}'
curl -sS -m 20 -H @/root/.mzn-auth -X POST "$B/api/users/u1001/reset"
curl -sS -m 20 -H @/root/.mzn-auth -X POST "$B/api/users/u1001/revoke_sub"
curl -sS -m 20 -H @/root/.mzn-auth -X POST "$B/api/nodes/1/resync"
```

| Field | Meaning |
|---|---|
| `expire_strategy` | `never`, `fixed_date`, `start_on_first_use` |
| `expire_date` | ISO datetime, for `fixed_date` |
| `usage_duration` | **Seconds**, for `start_on_first_use` |
| `activation_deadline` | Optional. After it the clock starts even without a connection |
| `data_limit` | **Bytes**. 0 is unlimited |
| `service_ids` | The services the user can use |

Traps:

- Lists are paged: read `items` and `total`.
- Usernames are stored in lower case. Match `^\w{3,32}$`, with no dash.
- `data_limit: null` in an update is **ignored**. Send 0 to make a user unlimited.
- `service_ids: null` leaves the services as they are.
- Change `expire_strategy` and its matching field in the same request.
- `DELETE /api/users/expired` removes many users at once. Read the filter twice.
- The subscription path is `/sub/USERNAME/KEY`. Revoking changes the key and breaks the old link.

## 6. Backup, restore test, upgrade, rollback

There is no backup command. Do it by hand.

```bash
TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
# SQLite install
sqlite3 /var/lib/marzneshin/db.sqlite3 ".backup '/root/backup/mzn-$TS.sqlite3'"
# MariaDB install: uses the password already inside the container, prints nothing
docker compose -f /etc/opt/marzneshin/docker-compose.yml exec -T db \
  sh -c 'mariadb-dump -u root -p"$MARIADB_ROOT_PASSWORD" --single-transaction marzneshin' \
  > "/root/backup/mzn-$TS.sql"
tail -1 "/root/backup/mzn-$TS.sql"     # must say "Dump completed"
tar -czf "/root/backup/mzn-files-$TS.tgz" --exclude='*/mysql' \
  /etc/opt/marzneshin /var/lib/marzneshin /var/lib/marznode
docker inspect --format '{{.Config.Image}} {{.Image}}' $(docker ps -q) > "/root/backup/mzn-images-$TS.txt"
```

The names `db` and `marzneshin` are the installer's defaults. If the password was changed later, the container variable is stale and the dump fails with access denied. Then use a root-only client file.

**Restore test:** same image versions on a spare host, `down`, restore files and database, `up`, then check users, services, one subscription and a real connection.

**Upgrade** (impact: the panel and local node restart): change the tag, then `marzneshin restart`. **Rollback:** `marzneshin down`, old tag, old database copy, `marzneshin up`.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Bot for Marzban gets 404 or 422 | Wrong API family | `curl -i $B/api/admins/token` | Use a Marzneshin client |
| Node unhealthy | Port 53042 closed, wrong `client.pem`, or `INSECURE` mismatch | `nc -vz NODE 53042`; node logs | Fix the rule or copy the certificate again |
| User sees no servers | Service has no inbounds, or the inbound has no host | `GET /api/services`, hosts page | Attach them |
| Users out of date on a node | Missed sync after a network cut | `POST /api/nodes/ID/resync` | Resync |
| Unlimited did not apply | `data_limit: null` | Read the user back | Send 0 |
| User expired at once | Date in the past, or the wrong strategy | Read the user back | Send strategy and date together |
| Panel cannot reach its database | Password changed in one place only. The URL in the Compose `environment` block wins over `.env` | `marzneshin logs` | Make the Compose file and the database match |
| Node healthy, no traffic | Firewall or filtered path | Real client from Iran | [iran-filtering.md](../../references/iran-filtering.md) |

## 8. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Panel and nodes abroad, two or more relays in Iran, relay names in the hosts. See [architecture.md](../../references/architecture.md).
- Hysteria2 and other UDP backends often pass a quick test and then die. See the UDP row in [iran-filtering.md](../../references/iran-filtering.md#1-signature-table).
- Pull images abroad and move them with `docker save` and `docker load`.

## 9. Leaving Marzneshin

- [PasarGuard/migrations](https://github.com/PasarGuard/migrations) supports Marzneshin as a source. It also builds a redirect map so old subscription links keep working. See [pasarguard.md](pasarguard.md).
- [remnawave/migrate](https://github.com/remnawave/migrate) supports it too. See [remnawave.md](remnawave.md#8-migrate-in).

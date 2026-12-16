# PasarGuard runbook

**Source:** https://github.com/PasarGuard/panel (node: https://github.com/PasarGuard/node, scripts: https://github.com/PasarGuard/scripts, docs: https://docs.pasarguard.org)
**Trust:** `verified`, `official`. **Licence:** AGPL-3.0 (node: GPL-3.0).
**Upstream activity:** panel v5.6.0 and node v0.5.7 (2026-11-03), last push 2026-12-16 (checked 2026-12-16).
**One line:** the active fork of Marzban: one central panel, many remote nodes, groups, several cores, resellers with roles.

- **Choose it** for a fleet with many locations, relays and resellers.
- **Do not choose it** for one small box where the panel and proxy share a server and nobody needs nodes. [3x-ui](3x-ui.md) or [S-UI](s-ui.md) is simpler there.

This page covers install, commands, API, backup and upgrade. For running a live fleet read [references/pasarguard.md](../../references/pasarguard.md): restart semantics, inbound cleanup, hosts and groups, usage tables, relays, connection pools. Also see the [setup checklist](../../references/panels.md#3-new-pasarguard-panel-checklist) and [API and restore evidence](../../docs/api-restore-validation.md).

## 1. Facts

| Item | Panel | Node |
|---|---|---|
| App dir | `/opt/pasarguard` (`.env`, `docker-compose.yml`, `backup/`) | `/opt/pg-node`, or `/opt/NAME` |
| Data dir | `/var/lib/pasarguard`; PostgreSQL at `/var/lib/postgresql/pasarguard` | `/var/lib/pg-node`, certificate `certs/ssl_cert.pem` |
| CLI | `/usr/local/bin/pasarguard` | `/usr/local/bin/pg-node`, or `NAME` |
| Image | `pasarguard/panel` | `pasarguard/node` |
| Port | 8000 | service 62050 (gRPC) |
| Logs | `pasarguard logs` | `pg-node logs` |
| Database | TimescaleDB (recommended), PostgreSQL, MySQL, MariaDB, SQLite | none |

**The panel runs no Xray.** Without a node nothing works, even on one server. **Restarting the panel restarts Xray on every node**, see [restart semantics](../../references/pasarguard.md).

## 2. Install (reviewed)

```bash
curl -fsSLo /root/pasarguard.sh https://raw.githubusercontent.com/PasarGuard/scripts/main/pasarguard.sh
less /root/pasarguard.sh
bash /root/pasarguard.sh install --database timescaledb --version v5.6.0
```

Use SQLite only for tests. Other flags: `--ssl --ssl-domain panel.example.com`, `--no-ssl`, `--pre-release`.

**Create the owner.** This changed between versions:

| Version | How |
|---|---|
| v5.0.0 and later | `pasarguard cli generate-temp-key` prints a one-time key. The operator opens the login page and creates the owner with it |
| v4 and earlier | `pasarguard cli admin create --sudo`, the operator types the password |

The old command does not exist in v5. Old guides still show it.

**Add a node** on each exit:

```bash
curl -fsSLo /root/pg-node.sh https://raw.githubusercontent.com/PasarGuard/scripts/main/pg-node.sh
less /root/pg-node.sh
bash /root/pg-node.sh install --name de-1 --version v0.5.7 --use-grpc --self-signed --service-port 62050
```

It asks for an API key or makes one. Register the node in the panel with its address, port, API key and the content of `ssl_cert.pem`. `de-1 status` prints the API key, so do not paste that output into a chat. **Never reuse a name that exists on the server or in the panel.**

First-run hardening:

1. TLS on the panel: `UVICORN_SSL_CERTFILE` and `UVICORN_SSL_KEYFILE` in `.env`, or a reverse proxy. Change the port.
2. Open the node port to the panel address only.
3. pgAdmin or phpMyAdmin may be part of the Compose file. Bind it to localhost or remove it.
4. Pin image tags. `latest` is not a rollback plan.
5. Create an API key or a limited role per bot. Never give a bot the owner login.

## 3. Daily commands

| Task | Command | Impact and rollback |
|---|---|---|
| Status, logs | `pasarguard status`, `pasarguard logs` | none |
| Restart panel | `pasarguard restart` | **All nodes restart Xray. Every user drops for seconds.** Do it in a quiet hour |
| Edit settings | `pasarguard edit-env`, `pasarguard edit` | Needs the restart above. Copy the file first |
| Terminal UI | `pasarguard tui` | Depends on what you do in it |
| Node status | `pg-node status` | Prints the API key |
| Node restart | `pg-node restart -n` | Users on that node drop |
| Node core | `pg-node core-update --version VERSION` | Users on that node drop. Roll back with the old version |
| Node certificate | `pg-node renew-cert` | The panel needs the new certificate, or the node goes offline |
| Iran geo files | `pg-node geofiles iran` | Restart the node to use them **(verify)** |

Reconnect one node through the API instead of restarting the panel.

## 4. API

Docs are served at `/docs` when `DOCS=True`. Two ways to log in:

- `X-Api-Key: pg_key_...` from the API keys page. A key can have its own permissions, an expiry and a request limit. Best for bots.
- `POST /api/admin/token` (form) returns a Bearer token.

```bash
B=https://panel.example.com
# operator writes /root/.pg-auth, mode 600:  X-Api-Key: <KEY>
curl -sS -m 20 -H @/root/.pg-auth "$B/api/groups"
curl -sS -m 20 -H @/root/.pg-auth "$B/api/user/u1001"
curl -sS -m 20 -H @/root/.pg-auth -H 'Content-Type: application/json' -X POST "$B/api/user" -d '{
  "username":"u1001","group_ids":[1],
  "data_limit":53687091200,
  "status":"on_hold","on_hold_expire_duration":2592000}'
curl -sS -m 20 -H @/root/.pg-auth -H 'Content-Type: application/json' -X PUT "$B/api/user/u1001" \
  -d '{"status":"active","expire":"2027-01-31T00:00:00Z"}'
curl -sS -m 20 -H @/root/.pg-auth -X POST "$B/api/user/u1001/reset"
curl -sS -m 20 -H @/root/.pg-auth -X POST "$B/api/user/u1001/revoke_sub"
curl -sS -m 20 -H @/root/.pg-auth "$B/api/nodes"
curl -sS -m 20 -H @/root/.pg-auth -X POST "$B/api/node/1/reconnect"
```

| Field | Meaning |
|---|---|
| `group_ids` | Required. No group means no servers |
| `data_limit` | **Bytes**. 0 is unlimited |
| `expire` | ISO datetime or Unix **seconds**. 0 is none. Responses return a datetime |
| `on_hold_expire_duration` | **Seconds** from first use, with `status: on_hold` |
| `hwid_limit` | Device limit |
| `next_plan` | The plan that starts when this one ends |
| `username` | 3 to 128 characters |

Traps:

- **`POST /api/users/reset` (plural) resets everyone and restarts all nodes.** The one you want is `/api/user/NAME/reset`.
- A Marzban bot that sends `proxies` and `inbounds` will not work. Use `proxy_settings` and `group_ids`.
- Create returns 201. Some bots test for 200 only.
- A timeout on create does not mean it failed. Read the user before you send it again.
- `GET /api/workers/health` shows background workers. Use it when usage stops counting.

## 5. Backup and restore

```bash
pasarguard backup
ls -l /opt/pasarguard/backup/
```

- A good run **removes the older local archives**. Copy each one off the server.
- Archives are **not encrypted** and contain `.env`. Store them like a password.
- `pasarguard backup-service` sends them to Telegram on a schedule. That chat then holds your secrets.

| Restore | Command |
|---|---|
| Check only, changes nothing | `pasarguard restore FILE --check` |
| Empty recovery host, same image digests | `pasarguard restore FILE --fresh` |
| Existing install of the same engine | `pasarguard restore FILE` (impact: panel down, all users drop; take a new backup first) |

Restore does not cross database engines. Use [PasarGuard/db-migrations](https://github.com/PasarGuard/db-migrations) for that, on the same panel version. Errors go to `/opt/pasarguard/backup/pasarguard_restore_error.log`.

**Restore test:** run `--check`, then `--fresh` on an isolated host whose address is not in any DNS record. Block its outbound traffic to your real nodes. A restored panel holds live node keys and will try to control them.

## 6. Upgrade and rollback

1. Read every release note between the two versions. v5 changed admins to roles and removed CLI admin creation.
2. Record current tags and digests: `docker compose -f /opt/pasarguard/docker-compose.yml images`.
3. `pasarguard backup`, and copy it away.
4. Set the new tag in the Compose file, then `pasarguard restart`. Impact: all users drop for seconds, longer if a migration runs.
5. Check `/api/nodes`, one subscription, and a real connection through a relay.
6. Update nodes one at a time.

**Rollback:** `pasarguard down`, the old tag, restore the pre-upgrade database, `pasarguard up`. An old panel on a migrated database does not start.

An unattended version of this, with dump and automatic rollback, is in [references/pasarguard.md](../../references/pasarguard.md) and `scripts/panel/scheduled_panel_update.sh`.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `cli admin create` is unknown | v5 | `pasarguard cli --help` | `generate-temp-key` |
| Node offline | Port closed, changed certificate or key, duplicate name | `nc -vz NODE 62050`; `pg-node logs` | Fix the rule; paste the new certificate; rename |
| Node connected, core stopped | Bad core config, or the exit rebooted | Node logs | Fix the core, then reconnect the node |
| User active, subscription empty | No group, group without inbounds, or inbound without a host | User, group and host pages | Attach them |
| Panel slow or 500 at peak | Connection pool is used up | Logs for pool timeouts | Pool section in the reference. `UVICORN_WORKERS` above 1 needs NATS |
| `database driver` error after moving from Marzban | Old sync driver in the URL | `.env` | `sqlite+aiosqlite`, `mysql+asyncmy`, `postgresql+asyncpg` |
| Everyone dropped for seconds | Someone restarted the panel or reset all users | Audit log, container start time | Use per-node reconnect |
| Subscriptions 404 after a move | `SUBSCRIPTION_PATH` or the prefix changed | `.env`, old link | Restore the old path |
| Node healthy, no traffic from Iran | Filtered relay or exit | Data test from two relays | [iran-filtering.md](../../references/iran-filtering.md) |

## 8. Migrate from Marzban

Official guide: https://docs.pasarguard.org/en/migration/marzban. Shape of the job, with a full outage while it runs:

1. Take a Marzban backup and a provider snapshot. Record versions.
2. `marzban down`.
3. Move `/opt/marzban` to `/opt/pasarguard` and `/var/lib/marzban` to `/var/lib/pasarguard`.
4. In `.env` fix the paths, switch to an async database driver, and rename `V2RAY_SUBSCRIPTION_TEMPLATE` to `XRAY_SUBSCRIPTION_TEMPLATE`. In `xray_config.json` fix the certificate paths.
5. In the Compose file change the service name and the image. For MySQL, dump and import under the new database name.
6. Install the `pasarguard` script, then `pasarguard restart`.
7. **Install PasarGuard nodes on every exit, including the old master.** Marzban nodes cannot be reused.

Users and links survive when the subscription path and JWT secret come across with the database. Lost: nodes, and the Xray that ran on the master. A fresh install followed by a database import also loses the `.env` settings.

**Rollback:** stop PasarGuard, move both directories back, restore the original `.env`, Compose file and database, `marzban up`. Keep the old nodes installed until users are confirmed.

Marzneshin and x-ui sources: [PasarGuard/migrations](https://github.com/PasarGuard/migrations) (last push 2026-05-31). It writes a map of old to new links and a small redirect service so old subscription URLs keep working.

## 9. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Keep the panel and nodes abroad, with two or more relays per location. Hosts carry the relay name. Details: [references/pasarguard.md](../../references/pasarguard.md), [architecture.md](../../references/architecture.md).
- For a server inside Iran the scripts repo has an offline path in `iran-sanction/`: `pasarguard-standalone.tar.gz` and `pg-node-standalone.tar.gz` in the releases. The bundles contain scripts, **not** images. Pull the images abroad, `docker save`, copy, `docker load`.
- `iran-sanction/mirror.sh` measures Iranian apt and Docker mirrors and then **rewrites `/etc/apt/sources.list` and `/etc/docker/daemon.json` and restarts Docker** (all containers drop). Run it with `DRY_RUN=true` first and keep copies of both files.
- If panel-to-node links are slow or cut, see the sections on slow links and keep-alive in the reference.

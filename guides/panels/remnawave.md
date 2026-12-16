# Remnawave runbook

**Source:** https://github.com/remnawave/panel (backend: https://github.com/remnawave/backend, node: https://github.com/remnawave/node, docs: https://docs.rw)
**Trust:** `verified`, `official`. **Licence:** AGPL-3.0.
**Upstream activity:** backend 3.4.11 (2026-11-14), node 3.4.6, last push 2026-12-06 (checked 2026-12-16).
**One line:** a panel on Docker, PostgreSQL and Valkey that controls Xray on separate nodes, with a typed API and device limits.

- **Choose it** for a new multi-node fleet where bots use a clean API and you are at ease with Docker and a reverse proxy.
- **Do not choose it** for one small server (the panel wants 2 GB RAM and 2 cores on its own), or when you must sell "starts at first use". It has **no on-hold status**.

Do not mix in steps from community installers. They change paths and the proxy. Related: [API and restore evidence](../../docs/api-restore-validation.md), [panels reference](../../references/panels.md).

## 1. Facts

| Item | Panel | Node |
|---|---|---|
| Dir | `/opt/remnawave` (`docker-compose.yml`, `.env`) | `/opt/remnanode` |
| Containers | `remnawave`, `remnawave-db`, `remnawave-redis` | `remnanode` |
| Image | `remnawave/backend` | `remnawave/node` (has Xray inside) |
| Ports | 127.0.0.1:3000 app, 127.0.0.1:3001 metrics and `/health`, 127.0.0.1:6767 database | `NODE_PORT`, 2222 in the sample |
| Data | Docker volume `remnawave-db-data` | none worth keeping |
| Optional | `/opt/remnawave/subscription`, container `remnawave-subscription-page`, 127.0.0.1:3010 | |
| Logs | `docker compose logs -f -t` | same, and `docker exec remnanode xlogs` for Xray |
| Rescue CLI | `docker exec -it remnawave cli` | `docker exec -it remnanode cli` |

Words you need: a **config profile** is a full Xray config. A **node** runs one profile with chosen inbounds. An **internal squad** lists the inbounds a user may use. A **host** is what the subscription shows. An **external squad** changes templates and headers for a group.

## 2. Install (reviewed)

```bash
VER=3.4.11
mkdir -p /opt/remnawave && cd /opt/remnawave
curl -fsSLo docker-compose.yml "https://raw.githubusercontent.com/remnawave/backend/${VER}/docker-compose-prod.yml"
curl -fsSLo .env "https://raw.githubusercontent.com/remnawave/backend/${VER}/.env.sample"
chmod 600 .env
less docker-compose.yml
sed -i "s|image: remnawave/backend:3$|image: remnawave/backend:${VER}|" docker-compose.yml
```

The operator sets the secrets. Upstream's commands generate them in place and print nothing:

```bash
sed -i "s/^APP_SECRET=.*/APP_SECRET=$(openssl rand -hex 64)/" .env
sed -i "s/^METRICS_PASS=.*/METRICS_PASS=$(openssl rand -hex 64)/" .env
sed -i "s/^WEBHOOK_SECRET_HEADER=.*/WEBHOOK_SECRET_HEADER=$(openssl rand -hex 64)/" .env
pw=$(openssl rand -hex 24); sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$pw/" .env
sed -i "s|^\(DATABASE_URL=\"postgresql://postgres:\)[^\@]*\(@.*\)|\1$pw\2|" .env; unset pw
```

Set `FRONT_END_DOMAIN` (panel name) and `SUB_PUBLIC_DOMAIN` (name plus path, no scheme, no slash at the end). Then run `docker compose up -d`.

**A reverse proxy with HTTPS is required.** The app closes the connection with no answer unless the request has `X-Forwarded-For` and `X-Forwarded-Proto: https`. `curl http://127.0.0.1:3000` giving an empty reply is normal. Health is on the metrics port:

```bash
curl -fsS http://127.0.0.1:3001/health
```

The first visitor registers the super admin, so the operator does this at once, before the name is shared.

**Node:** in the panel open Nodes, Management, `+`, set the port, and copy the Compose file it shows. Save it in `/opt/remnanode/docker-compose.yml`, change `latest` to a tag, and start it. The `SECRET_KEY` inside is a credential. Open `NODE_PORT` to the panel address only.

First-run hardening: keep every port on 127.0.0.1, protect the panel name with one of the upstream "panel security" proxies or an IP allow list, put subscriptions on a different name through the subscription page, and make a scoped API token per bot.

## 3. Daily commands

| Task | Command | Impact and rollback |
|---|---|---|
| Status | `cd /opt/remnawave && docker compose ps` | none |
| Panel logs | `docker compose logs -t --tail 200 remnawave` | none |
| Restart panel | `docker compose down && docker compose up -d` | Panel and subscriptions are down for seconds. Nodes keep serving users |
| Apply `.env` | same command | `docker compose restart` does **not** load a changed `.env` |
| Restart node | in `/opt/remnanode`, same | Users on that node drop |
| Xray log | `docker exec remnanode xlogs` | none |
| Running Xray config | `docker exec -it remnanode cli --dump-config` | none, output is secret |
| Lost admin | rescue CLI, "Reset superadmin" | Removes the admin. Register again at once |
| Password login switched off by mistake | rescue CLI, "Enable password authentication" | none |
| "Reset certs" in the rescue CLI | avoid | Breaks the trust between the panel and nodes |

## 4. API

Create a token in Settings, API Tokens. It has a name, an expiry in days and scopes. A token cannot create other tokens. Interactive docs sit under `/backend-tools/swagger` and `/backend-tools/scalar` in v3, behind the admin login.

```bash
B=https://panel.example.com
# operator writes /root/.rw-auth, mode 600:  Authorization: Bearer <TOKEN>
curl -sS -m 20 -H @/root/.rw-auth "$B/api/internal-squads"
curl -sS -m 20 -H @/root/.rw-auth "$B/api/users/by-username/u1001"
curl -sS -m 20 -H @/root/.rw-auth -H 'Content-Type: application/json' -X POST "$B/api/users" -d '{
  "username":"u1001",
  "expireAt":"2027-01-31T00:00:00.000Z",
  "trafficLimitBytes":53687091200,"trafficLimitStrategy":"NO_RESET",
  "activeInternalSquads":["00000000-0000-0000-0000-000000000000"]}'
curl -sS -m 20 -H @/root/.rw-auth -H 'Content-Type: application/json' -X PATCH "$B/api/users" \
  -d '{"username":"u1001","trafficLimitBytes":107374182400}'
curl -sS -m 20 -H @/root/.rw-auth -H 'Content-Type: application/json' \
  -X POST "$B/api/users/USERID/actions/extend" -d '{"days":30}'
curl -sS -m 20 -H @/root/.rw-auth -X POST "$B/api/users/USERID/actions/reset-traffic"
curl -sS -m 20 -H @/root/.rw-auth -X POST "$B/api/users/USERID/actions/revoke"
curl -sS -m 20 -H @/root/.rw-auth "$B/api/nodes"
```

| Field | Meaning |
|---|---|
| `expireAt` | **Required.** ISO 8601 with zone. No "unlimited" value: use a far date |
| `trafficLimitBytes` | **Bytes**. 0 is unlimited |
| `trafficLimitStrategy` | `NO_RESET`, `DAY`, `WEEK`, `MONTH`, `MONTH_ROLLING` |
| `hwidDeviceLimit` | Devices. 0 switches the limit off for that user. Null uses the global default |
| `activeInternalSquads` | UUIDs. An update **replaces** the list |
| `username` | 3 to 36: letters, digits, `_`, `-` |
| `tag` | Capital letters, digits, `_`, 16 at most |

**v2 to v3 broke clients.** Since 3.0.0 a user is addressed by a numeric `id`. The user `uuid` is gone from routes, bodies and responses. A v2 bot fails on update, reset and delete. Delete calls also return a different status code.

Traps:

- All data is inside `response`.
- The link is `response.subscriptionUrl`.
- `PATCH` refuses an `expireAt` in the past. To stop a user use `actions/disable`.
- `extend` on an expired user counts from now and activates the user. On a `LIMITED` or `DISABLED` user it moves the date but the user **stays blocked**. Reset traffic or enable as well.
- A user without a squad gets an empty subscription.
- "Start at first use" must be done in the bot: create with a far date, watch for the first connection (webhook), then set the real date.

## 5. Backup and restore

```bash
cd /opt/remnawave; TS=$(date +%Y%m%d-%H%M%S); install -d -m 700 /root/backup
docker exec remnawave-db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "/root/backup/rw-$TS.dump"
docker exec -i remnawave-db pg_restore -l < "/root/backup/rw-$TS.dump" | head
tar -czf "/root/backup/rw-files-$TS.tgz" /opt/remnawave
docker compose images > "/root/backup/rw-images-$TS.txt"
```

The `.env` must be in the backup. `APP_SECRET` signs logins and API tokens, so with a new one every token stops working. The archive is secret. Copy it off the server.

**Restore test** on an isolated host:

```bash
cd /opt/remnawave
docker compose up -d remnawave-db
docker exec -i remnawave-db sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists' < rw.dump
docker compose up -d
```

Use the same image versions. Block outbound traffic from the test host to your nodes, or the copy will start to control them. Check users, squads, hosts, one subscription and a real connection.

A community tool exists: [distillium/remnawave-backup-restore](https://github.com/distillium/remnawave-backup-restore) (`community`, listed in the upstream docs, not reviewed here).

## 6. Upgrade and rollback

Panel first, then nodes one by one. Read the changelog at https://docs.rw/changelog.

```bash
cd /opt/remnawave     # take the backup of section 5 first
sed -i 's|image: remnawave/backend:.*|image: remnawave/backend:NEW_TAG|' docker-compose.yml
docker compose pull && docker compose down && docker compose up -d
docker compose logs -t --tail 100 remnawave
```

Database migrations run at container start. **Rollback** therefore needs the old tag **and** the old dump. An old image on a migrated database is not safe.

**v2 to v3 traps:**

- The v3 Compose file uses PostgreSQL 18 with the volume at `/var/lib/postgresql`. v2 used PostgreSQL 17 at `/var/lib/postgresql/data`. Do **not** copy the new Compose file over an existing install: the database will not start, or starts empty. Keep the old `remnawave-db` block, or move by dump and restore.
- `JWT_AUTH_SECRET` and `JWT_API_TOKENS_SECRET` became one `APP_SECRET`. Plan to reissue all API tokens, including the one in the subscription page **(verify in the release notes)**.
- Update or replace every bot (numeric ids, section 4) before the upgrade.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Empty reply or 502 from the panel name | Proxy does not send the forwarded headers | Log: `Reverse proxy and HTTPS are required.` | Add both headers |
| Container exits at start | Migration failed or a secret is still `change_me` | `docker compose logs remnawave` | Fix `.env`, or restore the dump |
| Settings ignored after editing `.env` | Container restarted, not recreated | `docker compose ps` age | `down`, then `up -d` |
| Node offline | Port closed, wrong `SECRET_KEY`, clock wrong | `nc -vz NODE PORT` from the panel; node logs | Open to the panel; copy the key again with the rescue CLI |
| `SPAWN_ERROR: xray` on the node | Broken config profile | `docker exec remnanode xlogs` | Fix the profile in the panel |
| `A010`, `Failed to get system stats` | Xray is not running | same | same |
| Subscription 404 in some apps | Device limit is on and the app sends no HWID header, or a value outside `[a-zA-Z0-9=-]{10,64}` | User card, devices | Turn the limit off for the user, or delete old devices |
| Subscription empty | No squad, or no host for the inbound | User, squad, hosts | Assign them |
| Bot 404 on update after upgrade | v3 ids | Section 4 | Update the bot |
| All tokens invalid | `APP_SECRET` changed | `.env` history | Restore the old value |
| Node connected, no traffic from Iran | Filtered path | Data test from two relays | [iran-filtering.md](../../references/iran-filtering.md) |

## 8. Migrate in

[remnawave/migrate](https://github.com/remnawave/migrate) (last push 2026-04-13) reads Marzban, Marzneshin or 3x-ui over their API and creates users in Remnawave. That is older than v3, so run a small test with `--last-users=5` first.

- Kept: username, quota, expiry, reset strategy, UUID and passwords, notes. Status with `--preserve-status`, the link hash with `--preserve-subhash`.
- Lost: used traffic, admins and resellers, nodes, hosts, inbounds, on-hold state (give those users a date by hand).
- The source password goes on the command line. Use the environment variables from its README and clear them afterwards.
- Old subscription links only work if the old name and path still reach something that understands them. Test one old link before you change DNS.

**Rollback:** the source panel is only read, so keep it running and point DNS back.

## 9. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Panel and nodes abroad. Put relay names in Hosts. At least two relays per location. See [architecture.md](../../references/architecture.md).
- The panel connects **to** the node. If a node must sit behind a relay, forward `NODE_PORT` for the panel address only.
- Serve the subscription page on its own name through a relay or a CDN. Keep the panel name private.
- Docker Hub may fail from Iran. The same images are at `ghcr.io/remnawave/backend`. Otherwise pull abroad and use `docker save` and `docker load`.

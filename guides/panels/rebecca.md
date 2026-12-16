# Rebecca runbook

**Source:** https://github.com/rebeccapanel/Rebecca (node: https://github.com/rebeccapanel/Rebecca-node)
**Trust:** `verified`, `official`, `community`. **Licence:** AGPL-3.0.
**Upstream activity:** v1.11.0 (2026-12-15), last push 2026-12-16 (checked 2026-12-16).
**One line:** a Marzban descendant rewritten in Go, with services, admin roles and an API that old Marzban bots mostly understand.

- **Choose it** when you want to stay close to Marzban's API and paths but need an active project.
- **Do not choose it** without a staging test. It releases often, and a database cannot go back to an older version. [PasarGuard](pasarguard.md) has a larger user base.

## 1. Facts

| Item | Value |
|---|---|
| App dir | `/opt/rebecca` (`.env`, `bin/rebecca-server`, `bin/rebecca-cli`, `.install-mode`) |
| Data dir | `/var/lib/rebecca` |
| CLI | `/usr/local/bin/rebecca` |
| Service | `rebecca.service` in binary mode, or a container from `rebeccapanel/rebecca` |
| Port | 8000, `/dashboard/`. It does not open by bare IP: use a name with TLS, or `ssh -L 8000:127.0.0.1:8000` |
| Node ports | 62050 (service) and 62051 (Xray API) on the **node**, opened to the panel only |
| Node to master | TCP 62443 on the **panel**, used only by nodes set to "Node to master" |
| Database | SQLite, MySQL, MariaDB |

`cat /opt/rebecca/.install-mode` tells you which mode is used. Xray runs on nodes.

## 2. Install (reviewed)

```bash
VER=v1.11.0
curl -fsSLo /root/rebecca.sh "https://raw.githubusercontent.com/rebeccapanel/Rebecca/${VER}/scripts/rebecca/rebecca-binary.sh"
less /root/rebecca.sh
bash /root/rebecca.sh install --database mariadb --version "$VER"
rebecca cli admin create --role full_access        # the operator types the password
```

Then: TLS with `rebecca ssl`, firewall 8000, 62050 and 62051 open to the panel only, phpMyAdmin off (`rebecca disable-phpmyadmin`), and one API key per bot.

## 3. Daily commands

| Task | Command | Impact |
|---|---|---|
| Status, logs | `rebecca status`, `rebecca logs` | none |
| Restart | `rebecca restart` | Panel and subscriptions down for seconds. Nodes: test on your version **(verify)** |
| Settings | `rebecca edit-env`, then restart | same |
| Update | `rebecca update` | Back up first. No database downgrade |
| Certificates | `rebecca ssl` | |

`core-update` is deprecated: manage Xray on the nodes.

## 4. API

Marzban's shape: `POST /api/admin/token` (form) gives a Bearer token. API keys (`rk_...`) also go in `Authorization: Bearer`.

```bash
B=https://panel.example.com
# operator writes /root/.rb-auth, mode 600:  Authorization: Bearer <KEY>
curl -sS -m 20 -H @/root/.rb-auth "$B/api/v2/services"
curl -sS -m 20 -H @/root/.rb-auth "$B/api/user/u1001"
curl -sS -m 20 -H @/root/.rb-auth -H 'Content-Type: application/json' -X POST "$B/api/user" -d '{
  "username":"u1001","service_id":1,"data_limit":53687091200,
  "status":"on_hold","on_hold_expire_duration":2592000}'
curl -sS -m 20 -H @/root/.rb-auth -X POST "$B/api/user/u1001/reset"
```

`expire` is Unix **seconds**, `data_limit` is **bytes**, `on_hold_expire_duration` is **seconds** from first use. A user takes either `proxies` with `inbounds`, or a `service_id`. Extra fields: `ip_limit`, `speed_limit_kbps`, `next_plans`. A bad token gives 401 "Could not validate credentials".

The panel also has an MCP endpoint at `/api/mcp`. A key that can reach it is an admin key.

## 5. Backup, upgrade, rollback

**Trap:** `rebecca backup` first deletes `/opt/rebecca/backup`, so only the newest archive stays. Read the error log and copy the archive off the server each time.

```bash
rebecca backup
cat /var/log/rebecca_backup_error.log
install -d -m 700 /root/backup && cp -a /opt/rebecca/backup/. /root/backup/
```

Restore test: same version on a spare host, stop, put `.env`, data and database back, start, check users, one link and real traffic. **Rollback = old version plus old database copy.** There is no migration back.

## 6. Move from Marzban

The repo has `scripts/rebecca/migrate_marzban_to_rebecca.sh` and one for nodes. The script **moves** `/opt/marzban` and `/var/lib/marzban` to Rebecca's paths, downloads the current installer from `master`, and uses the `latest` image. Impact: full outage while it runs.

Take a snapshot and a Marzban backup, run it on a clone first, then check one old subscription link. Rollback is the snapshot.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Dashboard refuses the IP address | By design | | Use the name, or an SSH tunnel |
| Node offline, normal mode | 62050 closed on the node, or certificate changed | `nc -vz NODE 62050` from the panel | Open to the panel, add the node again |
| Node offline, "Node to master" mode | 62443 closed on the panel, TLS ended by a proxy in front, or wrong name in the certificate | `nc -vz PANEL 62443` from the node; System, Settings, Nodes | Pass TCP through with TLS intact, fix the name |
| Start fails after going back a version | Database is newer | Logs | Restore the old database copy |
| Bot creates users with no servers | Marzban bot sends old tags | `GET /api/v2/services` | Send `service_id` |
| Guides say `docker compose`, nothing runs | Binary mode | `.install-mode` | `systemctl status rebecca` |

## 8. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Panel and nodes abroad, two or more relays per location, relay names in the hosts. "Node to master" helps when the panel cannot reach a node but the node can reach the panel. It also accepts a proxy for that link. The rest is as in [marzban.md](marzban.md#7-use-from-a-filtered-country).

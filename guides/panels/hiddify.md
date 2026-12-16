# Hiddify Manager runbook

**Source:** https://github.com/hiddify/Hiddify-Manager (panel code: https://github.com/hiddify/hiddifypanel)
**Trust:** `verified`, `official`. **Licence:** GPL-3.0.
**Upstream activity:** v14.2.0 (2026-11-06), last push 2026-12-14 (checked 2026-12-16).
**One line:** an all-in-one server that installs its own proxy front, cores, database and panel, with many protocols and domain types ready to use.

- **Choose it** for one clean server where you want many anti-filter options without writing core configs.
- **Do not choose it** on a server that does anything else. It takes ports 80 and 443 and runs its own HAProxy, MariaDB and Redis. Do not choose it if you need exact control of Xray inbounds.
- Hiddify Manager is the server. Hiddify App is the client. They are different projects.

Related: [API and restore evidence](../../docs/api-restore-validation.md), [panels reference](../../references/panels.md).

## 1. Facts (v13 and later)

| Item | Value |
|---|---|
| Install dir | `/opt/hiddify-manager` |
| State | `data/`: certificates, database, Redis, logs, backups. This is the part to back up |
| Generated | `generated/`: HAProxy, Xray and core configs. **Never edit, every apply overwrites it** |
| Panel config | `data/hiddify-panel/app.cfg` (secret) |
| CLI | `/usr/bin/hiddify`; with no argument it opens a menu |
| Public ports | 80 and 443, plus ports of the protocols you enable |
| Panel | `hiddify-panel` on 127.0.0.1:9000 behind HAProxy |
| Database | own MariaDB on 127.0.0.1:3306, unit `hiddify-mysql` |
| Logs | `data/log/` and `journalctl -u UNIT` |
| OS | Ubuntu 22.04, 24.04, 26.04; 1 GB RAM or more |

Main units: `hiddify-panel`, `hiddify-haproxy`, `hiddify-xray`, `hiddify-core`, `hiddify-mysql`, `hiddify-redis`, `hiddify-rpxy-l4`. Others exist only when the feature is on.

**Older guides are wrong for v13.** The upgrade moved almost everything:

| v12 | v13 and later |
|---|---|
| files in the root of the install dir | `scripts/`, `services/`, `data/`, `generated/` |
| `hiddify-singbox` | `hiddify-core` |
| MySQL data in `/var/lib/mysql` | `data/mysql/db` |
| separate Celery worker unit | removed |
| SSH proxy, ShadowTLS | removed |

Any cron job or script with a v12 path breaks. Leftovers are moved to `old/`.

## 2. Install (reviewed)

Use a fresh server. Upstream's one-liner is `bash <(curl https://i.hiddify.com/release)`. To read first and pin a version:

```bash
VER=v14.2.0
curl -fsSLo /root/hiddify-download.sh "https://raw.githubusercontent.com/hiddify/Hiddify-Manager/${VER}/scripts/common/download.sh"
less /root/hiddify-download.sh
bash /root/hiddify-download.sh "$VER"
```

That script fetches a second one, `scripts/common/hiddify_installer.sh`, from the same tag. Read it too. Docker support is experimental upstream.

First-run hardening:

1. `hiddify admin` prints the admin links. **A link holds the admin's secret id and gives access.** Never paste one into a chat or a ticket.
2. The operator sets an owner password in the panel.
3. Add your own domain, set it for the panel, and stop using links with the IP.
4. Make a separate admin for each reseller or bot.
5. Enable only the protocols you use. Each one is another thing that can be probed.

## 3. Daily commands

```bash
hiddify status
systemctl --no-pager --type=service list-units 'hiddify-*'
journalctl -u hiddify-panel -n 200 --no-pager
tail -n 100 /opt/hiddify-manager/data/log/hiddify_panel.err.log
ss -lntup | grep -E ':(80|443) '
```

| Task | Command | Impact and rollback |
|---|---|---|
| Apply config | `hiddify apply` | Rebuilds configs and restarts changed services. Users may drop for seconds. Undo by reverting the setting and applying again |
| Restart all | `hiddify restart` | Everyone drops |
| Restart one | `systemctl restart hiddify-xray` | Users on that core drop |
| Reinstall in place | `hiddify install` | Minutes of outage. Keeps `data/` |
| Show admin links | `hiddify admin` | Prints secrets |
| Reset owner password | `hiddify reset-password` | **Leaves the owner with an empty password.** The operator must set a new one at once |

Work out which layer fails before you change anything: **DNS**, **certificate**, **HAProxy**, **core**, **database**, **panel**. A dashboard that opens proves only HAProxy, panel and database.

## 4. API

Base: `https://HOST/ADMIN_PATH/api/v2/admin/`. Header: `Hiddify-API-Key: ADMIN_UUID`. The key is the admin's own id, so it has full power of that admin.

```bash
B=https://panel.example.com/ADMIN_PATH/api/v2
# operator writes /root/.hid-auth, mode 600:  Hiddify-API-Key: <ADMIN_UUID>
curl -sS -m 20 -H @/root/.hid-auth "$B/panel/info/"
curl -sS -m 20 -H @/root/.hid-auth "$B/admin/server_status/"
curl -sS -m 30 -H @/root/.hid-auth "$B/admin/user/"
curl -sS -m 20 -H @/root/.hid-auth -H 'Content-Type: application/json' -X POST "$B/admin/user/" -d '{
  "name":"u1001","usage_limit_GB":50,"package_days":30,"mode":"no_reset","start_date":null}'
curl -sS -m 20 -H @/root/.hid-auth "$B/admin/user/USER_UUID/"
curl -sS -m 20 -H @/root/.hid-auth -H 'Content-Type: application/json' -X PATCH "$B/admin/user/USER_UUID/" \
  -d '{"package_days":30,"start_date":"2027-01-01","current_usage_GB":0}'
curl -sS -m 20 -H @/root/.hid-auth -X DELETE "$B/admin/user/USER_UUID/"
```

| Field | Meaning |
|---|---|
| `usage_limit_GB`, `current_usage_GB` | **GB**, decimals allowed. Not bytes |
| `package_days` | **Days** |
| `start_date` | Date. **`null` means the days start at the first connection** |
| `mode` | `no_reset`, `daily`, `weekly`, `monthly`. The old `disable` is gone |
| `enable` | Switch. `is_active` is read only and also looks at quota and date |
| `uuid` | Optional on create. One that exists returns 400 |

Customer link: `https://DOMAIN/CLIENT_PATH/USER_UUID/`. The user side has its own API under `.../api/v2/user/`.

Traps:

- The trailing slash matters.
- An empty user list returns **404** with "You have no user". That is not a broken API.
- There is no expiry date field. Expiry is `start_date` plus `package_days`.
- Some older builds and forks return 500 on a v2 `PATCH` **after** saving it. Read the user back before you retry.
- `/api/v1/` still exists for old bots. Do not start new work on it.
- A wrong path or key gives a redirect or HTML page. Check that the reply is JSON.

## 5. Backup, restore, upgrade, rollback

Two kinds of backup. Take both.

```bash
# 1. The panel's own JSON dump: users, admins, domains, settings. Contains secrets.
sudo bash /opt/hiddify-manager/services/panel/backup.sh
ls -lt /opt/hiddify-manager/data/backup/ | head -3

# 2. The whole state directory. Impact: full outage while services are stopped.
hiddify stop
tar -C /opt/hiddify-manager -czf "/root/hiddify-data-$(date +%Y%m%d).tgz" data
hiddify start
```

- Old JSON files are deleted after `backup_keep_days`. 0 keeps them all.
- If a Telegram bot is set, each dump is also **sent to the super admins**. That chat then holds every secret.
- Copy both files off the server and take a provider snapshot.

**Restore test:** install the same version on a spare server, open the Backup page, upload the JSON, read the summary, then confirm. It writes the database and reinstalls. **The admin link can change**, so run `hiddify admin` afterwards. Check user count, one user's days and quota, domains, certificates, and one real connection.

On a new server change DNS for every domain, then let it issue certificates. Until DNS is right, certificates fail and most links do not work.

**Upgrade** (impact: several minutes, users drop): snapshot, then `hiddify upgrade release`. It makes a JSON dump first. Update parent and child panels in the same window.

**Rollback: use the snapshot.** The bundled downgrade script installs the latest release, not the one you had, so it is not a real rollback.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Panel does not open, proxies work | Panel or database unit down | `systemctl status hiddify-panel hiddify-mysql` | Read the error log, restart that unit |
| Nothing opens | HAProxy down, or another program took 80 or 443 | `ss -lntup`, `systemctl status hiddify-haproxy` | Remove the other web server |
| Certificate error | DNS does not point here, or port 80 closed | `dig +short DOMAIN`, `data/log/` | Fix DNS, then `hiddify apply` |
| Panel opens, no user connects | Core failed on a bad setting | `systemctl status hiddify-xray hiddify-core` | Undo the last change and apply |
| Manual edit disappeared | File was under `generated/` | | Change the setting in the panel |
| Script fails after the v13 upgrade | Old path or unit name | Section 1 | Update the script |
| Admin link dead after a restore | Paths and ids came from the backup | `hiddify admin` | Use the new link |
| Bot says the server is down, list is empty | 404 for zero users | `curl -i` | Treat that text as an empty list |
| One operator in Iran cannot connect | That domain or IP is filtered there | Data test per operator | Add another domain type or a relay. [iran-filtering.md](../../references/iran-filtering.md) |
| Disk full | Logs or old JSON dumps | `du -sh /opt/hiddify-manager/data/*` | Set `backup_keep_days`, trim logs |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Run it abroad. Users reach it straight, through a CDN domain, or through relays.
- The panel has domain types for direct, CDN, relay and Reality use. For a relay add the relay's name as a **relay** domain, so links carry it. Keep two or more relays per location.
- A relay in front must pass TCP 443 unchanged. HAProxy here picks the service by SNI, so a relay that ends TLS breaks Reality and others.
- Direct domains on a known exit IP are filtered first. Keep spare domains ready. See [cloudflare.md](../../references/cloudflare.md) for what a CDN can and cannot carry.
- The installer downloads from GitHub and package mirrors, so an install on a server inside Iran often stops half way. See the mirrors section of [node-lifecycle.md](../../references/node-lifecycle.md).

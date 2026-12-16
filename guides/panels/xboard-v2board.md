# V2Board, the wyx2685 fork, and Xboard

The panel family most Chinese-speaking sellers run: shop, users, tickets and subscriptions in one Laravel application, with separate node programs.

| | V2Board | wyx2685/v2board | Xboard |
|---|---|---|---|
| Source | https://github.com/v2board/v2board | https://github.com/wyx2685/v2board | https://github.com/cedar2025/Xboard |
| Trust | `deprecated` | `community` | `community` |
| State, checked 2026-12-16 | **unmaintained**. Last commit on master 2023-06-04 (1.7.4). Security fixes are not merged | active, last commit 2026-12-16. No releases, you follow `master` | fixes only. Last commit 2026-11-02. No version tags in Git, images tagged by commit |
| Licence | MIT | MIT | MIT |
| Stack | PHP 7.3+, MySQL, Redis | PHP 7.3+ in the README, 8.x in practice, MySQL, Redis | Laravel with Octane, Docker, SQLite or MySQL |
| Node program | old server APIs | [v2node](node-backends.md#3-v2node), V2bX | [Xboard-Node](node-backends.md#4-xboard-node), V2bX |
| Use it when | never. Migrate | you already run V2Board and want the smallest step | new install of this family |

- **Choose this family** when you need shop, coupons, invitation codes and tickets out of the box and your customers use Clash and sing-box clients.
- **Do not choose it** when you only need users and nodes for a bot. [PasarGuard](pasarguard.md), [Remnawave](remnawave.md) or [3x-ui](3x-ui.md) have smaller surfaces.
- This family had several remote account takeovers in 2026 (section 7). An instance that was not updated since 2026-11 must be treated as exposed.

## 1. Facts

| Item | Xboard (Docker) | wyx2685 (bare metal) |
|---|---|---|
| Install dir | the clone, for example `/opt/Xboard` | web root of the site, often made by aaPanel |
| Config | `.env`, settings in the database | `.env`, `config/v2board.php` written by the admin page |
| Database | `./.docker/.data/` (SQLite) or MySQL | MySQL |
| Service | Compose service `xboard`. Web, queue and WebSocket in one container | php-fpm or webman, plus `php artisan horizon`, plus one cron line |
| Port | 7001, HTTP | 80 and 443 through nginx |
| Admin path | random path from the installer, setting `secure_path` | same. Default is a checksum of `APP_KEY` |
| Logs | `docker compose logs xboard`, `./storage/logs` | `storage/logs`, `storage/logs/queue/queue.log` |
| CLI | `docker compose exec xboard php artisan ...` | `php artisan ...` |
| Node secret | one `server_token` for all nodes. Newer: one token per machine | one `server_token` |

**`APP_KEY` is the master secret.** It signs sessions and decides the default admin path. The public `.env.example` of Xboard contains a ready key. The installer replaces it. A copy of the file by hand does not. Check it:

```bash
cd /opt/Xboard
grep -c "$(grep '^APP_KEY=' .env.example | cut -d= -f2-)" .env    # must print 0
```

## 2. Install Xboard (reviewed)

Read the Compose file before you start it. Use your own admin address, not the one from the README: attackers try that one first.

```bash
cd /opt && git clone -b compose --depth 1 https://github.com/cedar2025/Xboard && cd Xboard
ls *.yaml && cat compose.yaml            # if only samples exist: cp compose.sample.yaml compose.yaml
```

Two changes before the first start:

1. Pin the image. Tags are short commit hashes, see the package page. `latest` moves without notice.
2. Publish port 7001 on localhost only.

```yaml
services:
  xboard:
    image: ghcr.io/cedar2025/xboard:d826a3b    # example, commit of 2026-11-02. Check that the tag exists
    ports:
      - "127.0.0.1:7001:7001"
```

```bash
docker compose run -it --rm -e ENABLE_SQLITE=true -e ENABLE_REDIS=true \
  -e ADMIN_ACCOUNT=owner@example.com xboard php artisan xboard:install
docker compose up -d && docker compose ps
```

The installer prints the admin URL and password once. Store them in a password manager. For more than a few hundred users answer the installer without `ENABLE_SQLITE` and give it MySQL.

Behind nginx. The WebSocket headers matter, the panel and its nodes talk over the same port:

```nginx
server {
    listen 443 ssl;
    server_name panel.example.com;
    ssl_certificate     /etc/ssl/panel/fullchain.pem;
    ssl_certificate_key /etc/ssl/panel/privkey.pem;
    location / {
        proxy_pass http://127.0.0.1:7001;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 300s;
    }
}
```

### First-run hardening

1. Log in, change the admin password, change the admin path in the system settings, then `docker compose restart` (impact: panel offline for some seconds, nodes keep serving).
2. Turn off login by mail link. It was the door of CVE-2026-39912.
3. Put the admin path behind an address list or a second login in nginx. Use a regular expression for both `/PATH` and `/api/v2/PATH`.
4. Separate domain for the subscription. Set it in the settings so that a block of the panel domain does not cut updates.
5. Nodes get the **machine token** (Xboard) or at least a firewall rule, so the shared `server_token` is useful only from node addresses.
6. Keep the host clean: no other site, SSH by key. Users reported fresh installs whose host scanned port 22 of others within a day ([issue 963](https://github.com/cedar2025/Xboard/issues/963), 2026-05-28). The cause was not proven.
7. Payment plugins: only the ones you use. Delete the others.

### wyx2685, for an existing V2Board

From its README. It changes the code in place, so take the backup of section 5 first. Impact: the site is down for some minutes. Rollback: old code directory and old database.

```bash
git remote set-url origin https://github.com/wyx2685/v2board
git checkout master
less update.sh                       # it runs git reset --hard and downloads the newest composer.phar
./update.sh
sed -i 's/^CACHE_DRIVER=.*/CACHE_DRIVER=redis/' .env
php artisan config:clear && php artisan config:cache && php artisan horizon:terminate
```

Then open the theme settings in the admin page and save them once. Local changes in the code are lost by `git reset --hard`.

## 3. Daily commands

| Task | Xboard | Impact and rollback |
|---|---|---|
| State | `docker compose ps`, `docker compose logs --tail 100 xboard` | none |
| Queue | `docker compose exec xboard php artisan horizon:status` | none. A dead queue means no mail, no order activation, no traffic statistics |
| Restart | `docker compose restart` | panel and subscription offline for seconds. Connected users are not cut |
| Reset an admin password | `docker compose exec xboard php artisan reset:password owner@example.com` | prints a new password on the screen. The old one stops working |
| Rebuild caches | `docker compose exec xboard php artisan optimize:clear` | slower for a minute |
| Pending migrations | `docker compose exec xboard php artisan migrate:status` | none |

Bare metal needs these two, or orders stay open and traffic is never counted:

```cron
* * * * * www php /www/wwwroot/panel.example.com/artisan schedule:run >> /dev/null 2>&1
```

and a supervisor for `php artisan horizon`, for example the `pm2.yaml` of the project or a systemd unit.

`reset:traffic`, `reset:user` and `clear:user` change every user. Never run them to "see what happens".

## 4. API

### Node API (UniProxy)

Both forks speak it. `node_type` is the protocol name. The token travels in the query of GET requests, so it lands in every access log on the way. Keep those logs private or turn them off for this path.

```bash
B=https://panel.example.com; read -rs TOK
Q="token=$TOK&node_id=1&node_type=vless"
curl -fsS "$B/api/v1/server/UniProxy/config?$Q" | jq 'keys'
curl -fsS "$B/api/v1/server/UniProxy/user?$Q" | jq '.users | length'
curl -fsS "$B/api/v1/server/UniProxy/alivelist?$Q" | jq '.alive | length'
```

| Call | Method | Body | Note |
|---|---|---|---|
| `/api/v1/server/UniProxy/config` | GET | | answers 304 when the ETag matches |
| `/api/v1/server/UniProxy/user` | GET | | user id, uuid, limits. Same ETag rule |
| `/api/v1/server/UniProxy/push` | POST | `{"USER_ID":[up,down]}` | **adds** traffic to customers. Never send a test |
| `/api/v1/server/UniProxy/alive` | POST | online addresses per user | feeds the device limit |
| `/api/v2/server/config` | GET | | used by v2node, for wyx2685 and Xboard |
| `/api/v2/server/machine/nodes` | Xboard only | `machine_id` and machine token | one token per server instead of one for all |

### Admin API (Xboard)

Path: `/api/v2/{secure_path}/...`, header `Authorization: Bearer`. The token comes from the login call. There are no narrow API keys: a token of an admin can do everything.

```bash
B=https://panel.example.com; P=ADMIN_PATH; read -rs AUTH
H="Authorization: $AUTH"                       # value of data.auth_data of the login answer
curl -fsS -H "$H" "$B/api/v2/$P/system/getSystemStatus" | jq .
curl -fsS -H "$H" "$B/api/v2/$P/system/getQueueStats" | jq .
curl -fsS -H "$H" "$B/api/v2/$P/server/manage/getNodes" | jq '.data | length'
curl -fsS -H "$H" "$B/api/v2/$P/plan/fetch" | jq '.data[] | {id,name}'
curl -fsS -H "$H" -X POST "$B/api/v2/$P/user/fetch" -H 'content-type: application/json' -d '{"current":1,"pageSize":10}' | jq '.total'
```

Writing calls exist for `user/generate`, `user/update`, `user/ban`, `user/resetSecret`, `order/assign` and `order/paid`. Read the controller of **your** commit first, the fields changed more than once.

Response traps:

- An error can come with HTTP 200 or 500 and a Chinese text in `message`. Test `status` and `data`, not only the code.
- Amounts are integers in cents.
- Traffic is in bytes, `transfer_enable` too, but plans hold it in gigabytes.
- Times are Unix seconds. `expired_at: null` means no end.
- `user/resetSecret` changes the subscription link and the uuid. The customer is offline until the next import.
- Answers of `order/paid` do not prove activation. Wait for the queue, then read the user.

## 5. Backup, restore test

Nothing is backed up by default. The scheduled backup is commented out in the code of Xboard.

```bash
cd /opt/Xboard && umask 077 && D=/root/backup/xboard-$(date +%F-%H%M) && mkdir -p "$D"
docker compose exec -T xboard php artisan backup:database     # writes storage/backup inside the container
docker compose cp xboard:/www/storage/backup/. "$D/"        # with MySQL outside, a mysqldump on that host is as good
cp -a .env compose.yaml plugins storage/theme "$D/"
docker compose images xboard | tee "$D/image.txt"
ls -l "$D" && gzip -t "$D"/*.gz
```

The path `storage/backup` is not a volume in the default Compose file, so the copy step is not optional. Keep one copy on another host: [guides/server/backup.md](../server/backup.md).

Restore test, on a spare host without any payment or mail settings: same image tag, same `.env`, import the dump, `docker compose up -d`, then compare the number of users and orders. Block outgoing mail first, or customers get reminders twice.

## 6. Upgrade and rollback

```bash
cd /opt/Xboard && docker compose config | grep image
# 1. backup of section 5   2. new tag in compose.yaml   3. then:
docker compose pull && docker compose up -d && docker compose logs -f --tail 50 xboard
```

The container runs `xboard:update` (database migrations) on every boot. Files from before 2026-04-19 do not, use:
`docker compose run -it --rm web php artisan xboard:update` before `up -d`.

- Impact: panel and subscription offline for one to three minutes. Users who are connected stay connected. Nodes keep the last user list.
- Rollback: old tag **and** old database. A migrated database with old code gives errors. `xboard:rollback` only undoes the last group of migrations and does not bring data back.
- Check after it: login, one subscription in two formats, one test order with balance, node state green, `horizon:status`.

**From V2Board to Xboard.** The command `migratefromv2b` knows the versions `dev231027`, `1.7.3` and `1.7.4`. MySQL only. Import the old database into an **empty** one on a new host, run the command, then follow the page for your version in [docs/en/migration](https://github.com/cedar2025/Xboard/tree/master/docs/en/migration). Keep the old `server_token` and subscription domain, or every customer must import again. The databases of wyx2685 have other columns than 1.7.4: test first (verify).

## 7. Security history

| Date | What | Affects | Fixed in |
|---|---|---|---|
| 2026-04-08 | [CVE-2026-39912](https://nvd.nist.gov/vuln/detail/CVE-2026-39912), 9.1: the mail login call returns the login link itself. Any account, the admin too, without mail access | V2Board 1.6.1 to 1.7.4, Xboard up to 0.1.9, when login by mail link is on | Xboard 2026-04-09, wyx2685 2026-04-10. V2Board: never |
| 2026-04-23 | credentials of payment gateways readable | Xboard | same day |
| 2026-05-01 | CVE-2026-37503 (script in theme HTML), CVE-2026-37504 (token in the GET query), CVE-2026-37505 (SQL injection in an admin sort field) | V2Board up to 1.7.4 | not in V2Board |
| 2026-05-22 | weak checks in password reset and registration codes | Xboard, wyx2685 | same day |
| 2026-08-29 | cancel race: double refund, plan for nothing ([issue 1021](https://github.com/cedar2025/Xboard/issues/1021)) | Xboard | commit `4f48e61` |
| 2026-10-17 | staff check passed with a crafted `auth_data` array, users dumped | wyx2685 | commit `e695843` |
| 2026-10-18 to 10-22 | forged payment callbacks | both | `cfabf39`, `322193c` |
| 2026-10-21 | PHP bugs CVE-2026-109618 and 109619, code execution without login | PHP before 8.2.35 | image rebuilt 2026-10-21. Bare metal: update PHP yourself |
| 2026-10-29 | subscription token check could be passed | Xboard | commit `e68fec5` |
| 2026-10-31, 11-02 | lookalike mail addresses treated as one account | both | `5a15dff`, `d826a3b` |
| 2026-12-16 | plan renewed for zero | wyx2685 | commit `1383631` |

Open at the time of the check: a report that payment callbacks can still be forged on Xboard after the fix ([issue 1080](https://github.com/cedar2025/Xboard/issues/1080), 2026-11-01, one reporter). Neither project publishes GitHub security advisories, so **watch the commits**.

After an exposed period, in this order: take it offline for the public, backup, update, rotate `APP_KEY`, all admin passwords, `server_token`, payment keys, mail password, Telegram bot token, then search the orders for paid ones without a gateway record and the users for unknown admins and staff. Changing `APP_KEY` logs everyone out and moves the default admin path. Flow: [incident-response.md](../security/incident-response.md).

```bash
docker compose exec xboard php artisan tinker --execute='echo \App\Models\User::where("is_admin",1)->orWhere("is_staff",1)->pluck("email");'
```

## 8. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Admin page empty or 404 | admin files missing, or path changed without restart | `docker compose logs xboard` | `docker compose restart`. Bare metal: `git submodule update --init --recursive --force` |
| Orders stay "processing" | queue dead | `horizon:status` | restart, read `storage/logs`. Never mark orders by hand before you know if the queue will also do it |
| All nodes red, users still online | cron, queue, clock, or `server_token` changed | node log, `config` call of section 4 | same token on both sides, NTP |
| Node gets 403 or "Invalid token" | token or `node_type` wrong | section 4 | `node_type` must match the node in the panel |
| Traffic of users stays at 0 | push fails, or the queue is dead | node log | fix the queue. Lost pushes are not recovered |
| Clash gets an old format or an error | User-Agent rules, protocol not supported by that format | [subscriptions.md](../clients/subscriptions.md#5-test-a-subscription-like-an-app-without-showing-the-link) | choose the template by client, update the client |
| Customer list works in sing-box, not in Clash | the format leaves out nodes it cannot express | compare counts | one node type that all formats know |
| 500 after an update | migration did not run | `php artisan migrate:status` | `xboard:update`, or rollback with the old database |
| Login loop behind a CDN | missing `X-Forwarded-Proto`, cached answers | curl with headers | no cache for `/api/`, header as in section 2 |
| Real client address is always the proxy | no trusted proxy | login log | pass the real address, and accept it only from your proxy |

## 9. Use from China

- The panel domain is blocked sooner or later: shop pages with the typical titles are easy to find. Keep the shop, the API for nodes and the subscription on three names with different registered domains.
- Customers update the subscription **without** a tunnel. Test the subscription name from mainland lines of three carriers: [china-filtering.md](../../references/china-filtering.md#4-diagnostic-procedure-vantage-points-inside-the-mainland).
- A CDN in front of the subscription works, but its free ranges are slow at night. Set long timeouts and no cache.
- Nodes pull from the panel. A node inside the mainland (a relay entry) must reach the panel through the tunnel or a proxy, not over the open border.
- Put relay addresses into the node as a second host name ("connect address"), and the real port as the server port. How to build the entry: [china-relays.md](../tunnels/china-relays.md).
- Never install the panel on a mainland server: data, domain filing and law all speak against it.

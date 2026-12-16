# SSPanel-UIM runbook

**Source:** https://github.com/Anankke/SSPanel-UIM, docs at https://docs.sspanel.io (repository [sspanel-docs](https://github.com/Anankke/sspanel-docs)).
**Trust:** `community`. **Licence:** MIT.
**Upstream activity:** 26.3.0 (2026-11-13), last push 2026-12-12 (checked 2026-12-16).
**One line:** the older of the two large Chinese shop panels: users, plans, tickets, payments and subscriptions in plain PHP.

- **Choose it** to keep an existing SSPanel site, or when Shadowsocks 2022, TUIC and Trojan are your protocols.
- **Do not choose it** for REALITY first. VLESS is only an option of the VMess node type, and the usual node program (XrayR) was wiped in July 2026. The [Xboard family](xboard-v2board.md) has better supported nodes.
- Many forks and paid "themes" exist. Treat a fork without public source as `unverified`.

## 1. Facts

| Item | Docker | Manual |
|---|---|---|
| Install dir | directory with `compose.yaml` and `.env` | `/var/www/sspanel` in the docs |
| Config | `.env` | `config/.config.php`, `config/appprofile.php`, the rest in the database |
| Database | MariaDB 11.8 container, volume `db` | MariaDB 10.11+ or MySQL 8.0+, strict mode off |
| Cache | Redis container | Redis 7+ |
| Web | FrankenPHP (Caddy inside), ports 80 and 443 | nginx and PHP 8.4+ |
| Services | `init` (migrations, runs once), `web`, `cron` | php-fpm and cron every 5 minutes |
| CLI | `docker compose exec web php xcat` | `php xcat` |
| Logs | `docker compose logs web cron init` | php-fpm log, log of the cron line |
| Node secret | `SSPANEL_MU_KEY` | `muKey` |

PHP: 26.1.0 is the last release for PHP 8.2 and 8.3. An old site goes to 26.1.0 first, then PHP 8.4, then 26.2.0 or later.

## 2. Install (reviewed)

There is no official one-click script. One-click scripts in old posts are from others.

```bash
mkdir -p /opt/sspanel && cd /opt/sspanel && umask 077
curl -fsSLO https://raw.githubusercontent.com/Anankke/SSPanel-UIM/master/docker/compose.yaml
less compose.yaml
cat > .env <<EOF
SSPANEL_BASE_URL=https://panel.example.com
SSPANEL_DB_PASSWORD=$(openssl rand -hex 24)
SSPANEL_VERSION=26.3.0
EOF
docker compose up -d && docker compose ps
docker compose logs init | tail -20
read -rsp 'admin password: ' PW; echo
docker compose exec web php xcat Tool createAdmin owner@example.com "$PW"
```

The name must already point to the server, ports 80 and 443 open, or the certificate fails. The registry has the tags `26.3.0`, `26.3` and `latest` (2026-12-16). Pin the full one. Behind your own nginx or a CDN set `SERVER_NAME=:80` and `SSPANEL_HTTP_PORT=127.0.0.1:8080`, and configure the trusted proxies as the docs show. Without that step every customer has the address of the proxy.

### First-run hardening

1. Manual install: `key` and `muKey` are `ChangeMe` in the example file. Both must be long random values **before** the first user exists. `key` signs the login cookie.
2. The manual guide tells you to switch off the firewall and SELinux. Do not. Open 80, 443 and your SSH port: [firewall.md](../security/firewall.md).
3. Web root is `public/`, never the project directory. Test: `curl -s -o /dev/null -w '%{http_code}\n' https://panel.example.com/config/.config.php` must not be 200.
4. Limit `/mod_mu/` to the addresses of your nodes: `checkNodeIp` in the config compares the caller with the node addresses. Add the same rule in the web server.
5. Admin account with two-factor login, and another mail address than the public contact.
6. Payment gateways: only those in use. Test one small payment and one **forged** callback.

## 3. Daily commands

| Task | Command | Impact and rollback |
|---|---|---|
| State | `docker compose ps` | none |
| Is cron alive | `docker compose logs --tail 20 cron` | none. Without it plans never end and mails stay in the queue |
| Restart | `docker compose restart web` | site offline for seconds, nodes keep serving |
| List of tools | `docker compose exec web php xcat Tool` | none |
| New admin | `... php xcat Tool createAdmin MAIL PASSWORD` | the password is in the shell history. Use a variable |
| **All users** | `resetPasswd`, `generateUUID`, `clearSubToken`, `resetPort`, `resetBandwidth` | every customer must import again, or loses counters. No undo without the database backup |

## 4. Node side

The node API is the old `mod_mu` family:

```bash
B=https://panel.example.com; read -rs KEY
curl -fsS "$B/mod_mu/func/ping?key=$KEY" | jq .
curl -fsS "$B/mod_mu/nodes/1/info?key=$KEY" | jq 'keys'
curl -fsS "$B/mod_mu/users?key=$KEY&node_id=1" | jq '.data | length'
curl -fsS "$B/mod_mu/func/detect_rules?key=$KEY" | jq '.data | length'
```

| Call | Method | Note |
|---|---|---|
| `/mod_mu/nodes/{id}/info` | GET | `custom_config` carries ports, network, TLS |
| `/mod_mu/users` | GET | list with uuid and password of every user |
| `/mod_mu/users/traffic` | POST | adds traffic. Since 2026-11-18 wrong values are refused |
| `/mod_mu/users/aliveip` | POST | online addresses |
| `/mod_mu/users/detectlog` | POST | hits of the audit rules |

Response traps: the key is in the query, so keep it out of logs. Every refusal, also the rate limit, is the same 401 with `Invalid request.` The panel compares `https://` plus the `Host` header with `webAPIUrl`: a call by IP address or by a second domain fails with the right key. Limits are 120 calls per minute per address and 1200 in total, so many nodes behind one address hit the limit. There is no admin API: the admin routes are commented out in the source. Bots that "support SSPanel" log in to the web pages or write to the database. Both break at updates.

| Node program | State 2026-12-16 | Note |
|---|---|---|
| XrayR | wiped 2026-07-03 | running copies work until the next protocol change |
| [modusnyan/XrayR](https://github.com/modusnyan/XrayR) | one person, last push 2026-07-15 | same config, `PanelType: "SSpanel"`. `unverified` |
| [Mtoly/XrayRP](https://github.com/Mtoly/XrayRP) | one person, 0.9.19 (2026-12-14) | supports more panels. `unverified` |
| [HoshinoNeko/XrayR](https://github.com/HoshinoNeko/XrayR) | one person, v0.9.8 (2026-12-11) | the docs of SSPanel name it for Hysteria2 nodes, from v0.9.6. `unverified` |
| soga | closed source, licence server of a third party | type `sspanel`. `unverified`: you cannot read what runs as root |

V2bX, v2node, Xboard-Node and ppanel-node do **not** speak this API.

With XrayR 0.9.4 write `allow_insecure`, `offset_port_node` and `enable_vless` in the custom config as **strings** (`"1"`, `"8443"`). Numbers and booleans are not read, and the node silently keeps its old config (SSPanel docs).

The same docs report a test of November 2026: one node on Xray 26.10 with REALITY worked with mihomo 1.19.34 and **failed** with sing-box 1.14.4, while the old core in XrayR 0.9.4 worked with both. Test your clients before a core update.

Port forwarding in front of a node: `offset_port_user` is the port in the subscription, `offset_port_node` the port the node opens. This is the clean way to put a relay in front: [china-relays.md](../tunnels/china-relays.md).

## 5. Backup, restore, upgrade, rollback

```bash
cd /opt/sspanel && umask 077 && D=/root/backup/sspanel-$(date +%F-%H%M) && mkdir -p "$D"
docker compose exec -T mariadb sh -c 'mariadb-dump -usspanel -p"$MARIADB_PASSWORD" sspanel' | gzip > "$D/db.sql.gz"
docker run --rm -v "$(basename "$PWD")_data:/data:ro" -v "$D:/backup" alpine tar czf /backup/data.tgz -C /data .
cp -a .env compose.yaml "$D/" && gzip -t "$D/db.sql.gz" && zcat "$D/db.sql.gz" | tail -1
```

The last line of a complete dump starts with `-- Dump completed`.

Upgrade with Docker: new `SSPANEL_VERSION` in `.env`, then `docker compose pull && docker compose up -d`.

- Impact: site offline for a minute. If a migration fails, `web` and `cron` stay **down** until you solve it: `docker compose logs init`.
- Rollback: old version in `.env` **and** the old database. Going back to an older image after a migration is not supported.
- Never run `php xcat Update` inside the container.

Manual install: `./update.sh release VERSION DB_VERSION`. The current script rolls code and config back by itself when a step fails. The database stays as it is.

## 6. Security history

| Date | What | Fixed in |
|---|---|---|
| 2023 | [CVE-2023-34965](https://nvd.nist.gov/vuln/detail/CVE-2023-34965): the subscription path `/link/` gave out information of users in 2023.3 | later 2023 releases |
| 2026-09-11 | Stripe amount was 100 times too high | 26.1.0 |
| 2026-11-12 | payment and balance changes not atomic (26.1.0), new-user coupon usable again (26.2.0), sort by any column in admin lists (26.3.0) | 26.3.0 has all three |
| 2026-11-17 | output in templates and tables not escaped | **only on master**, not in a release on 2026-12-16 |
| 2026-11-18 | traffic reports not checked, session cookie without SameSite, sign-in reward race | **only on master** |

The project has a [security policy](https://github.com/Anankke/SSPanel-UIM/blob/master/SECURITY.md). No advisory was published on GitHub on 2026-12-16. An install older than 26.3.0 that takes payments needs an update now. The escaping fix is not released yet: keep the admin path behind an address list until it is. Old forks (SSPanel v3, "malio", "metron" and similar) have none of these fixes.

## 7. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Site down after `up -d` | migration failed | `docker compose logs init` | fix the cause, or old image with old database |
| 500 on a manual install | PHP too old, rights, `vendor` missing | php-fpm log, `php -v` | PHP 8.4, `composer install --no-dev` |
| `mod_mu` refuses a correct key | wrong host name in the call | section 4 | call the name of `webAPIUrl`, with https |
| Nodes get 401 from time to time | rate limit, shared address | node log | raise `rate_limit_webapi_ip`, longer polling |
| Plans do not expire, no mails | cron dead | log of cron | start it, then check the number of queued mails before they all leave |
| Subscription misses nodes | class or group of the user, node hidden, format unable to carry it | user and node settings | class and group, or another format |
| Everybody has the same address in the login log | no trusted proxy | login log | proxy settings of the docs |

## 8. Use from China

The notes of [xboard-v2board.md](xboard-v2board.md#9-use-from-china) apply: three names for shop, node API and subscription, tests from three carriers, panel never on a mainland server. Shadowsocks nodes of SSPanel must not face the border directly, they match the [encrypted traffic rule](../../references/china-filtering.md#21-fully-encrypted-traffic-m). Put them behind an entry, or use TUIC and Trojan.

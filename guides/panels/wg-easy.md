# wg-easy runbook

**Source:** https://github.com/wg-easy/wg-easy (docs: https://wg-easy.github.io/wg-easy/latest/)
**Trust:** `verified`, `official`. **Licence:** AGPL-3.0.
**Upstream activity:** v15.5.0 (2026-10-24), last push 2026-12-16 (checked 2026-12-16).
**One line:** WireGuard plus a small web page in one container, for one interface.

- **Choose it** for a team or family VPN, or for admin access to servers.
- **Do not choose it** to sell service. There is an expiry date per client but no traffic quota, and upstream says the API is not stable. Use [WGDashboard](wgdashboard.md) for quotas.

## 1. Facts

| Item | Value |
|---|---|
| Image | `ghcr.io/wg-easy/wg-easy:15` |
| Compose dir | upstream uses `/etc/docker/containers/wg-easy` |
| State | one volume at `/etc/wireguard` |
| Ports | 51820/udp, 51821/tcp (web) |
| Needs | `NET_ADMIN`, `SYS_MODULE`, IP forwarding sysctls |
| Logs | `docker compose logs -f wg-easy` |

## 2. Install (reviewed)

```bash
VER=v15.5.0
mkdir -p /etc/docker/containers/wg-easy && cd /etc/docker/containers/wg-easy
curl -fsSLo docker-compose.yml "https://raw.githubusercontent.com/wg-easy/wg-easy/${VER}/docker-compose.yml"
less docker-compose.yml
docker compose up -d
```

- Change the tag `15` to the exact version.
- The web page needs HTTPS. `INSECURE=true` allows plain HTTP. Use it only with an SSH tunnel.
- Do not publish 51821 to the internet. Bind it to 127.0.0.1 and use a proxy.
- The setup wizard creates the admin. For unattended setup use the `INIT_*` variables and **remove them after the first start**.

## 3. Daily commands

```bash
cd /etc/docker/containers/wg-easy
docker compose ps
docker compose exec -it wg-easy wg show
docker compose exec -it wg-easy cli clients:list
docker compose exec -it wg-easy cli db:admin:reset      # the operator types the new password
docker compose restart wg-easy                          # impact: all peers drop for seconds
```

## 4. API

Base `/api`. Login is a session cookie or HTTP Basic. Basic does not work for a user with two-factor login. Pin the version before you build on it.

```bash
# operator writes /root/.wge-netrc, mode 600:  machine wg.example.com login USER password PASS
curl -sS -m 20 --netrc-file /root/.wge-netrc https://wg.example.com/api/client
curl -sS -m 20 --netrc-file /root/.wge-netrc -H 'Content-Type: application/json' \
  -X POST https://wg.example.com/api/client -d '{"name":"u1001","expiresAt":"2027-01-31"}'
curl -sS -m 20 --netrc-file /root/.wge-netrc https://wg.example.com/api/client/7/configuration
curl -sS -m 20 --netrc-file /root/.wge-netrc -X POST https://wg.example.com/api/client/7/disable
```

`expiresAt` is a date, or `null` for none. With `TRUSTED_PROXIES` set, a write without a matching `Origin` header gets 403. There is no rate limit, so keep it off the internet.

## 5. Backup, upgrade, rollback

```bash
cd /etc/docker/containers/wg-easy; install -d -m 700 /root/backup
docker compose images > /root/backup/wg-easy-images.txt
docker compose stop                                      # impact: all peers are down until start
docker compose cp wg-easy:/etc/wireguard /root/backup/wg-easy-data
docker compose start
```

**Restore test:** same tag, empty volume, copy the data back, start, log in, count clients. **Upgrade:** new tag, `docker compose pull && docker compose up -d`. **Rollback:** old tag **and** old data.

**v14 to v15 is a rewrite.** Export `wg0.json` from v14, then import it in the v15 wizard. Environment variables are not carried over, and 32-bit ARM is not supported. Keep v14 and its volume until every client is tested.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Login loops or "insecure" message | Page opened over HTTP | URL | HTTPS, or `INSECURE=true` behind a tunnel |
| 403 on API writes | `Origin` missing behind a trusted proxy | Response | Send `Origin` |
| Handshake, no internet | Forwarding sysctl missing | `docker compose exec wg-easy sysctl net.ipv4.ip_forward` | Restore the sysctls in Compose |
| No handshake | UDP 51820 closed or filtered | `tcpdump -ni any udp port 51820` on the host | Firewall or a relay |
| Container fails on start | No kernel module | `modprobe wireguard` on the host | Install the kernel package |

## 7. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Same limits as any WireGuard: often blocked on direct paths. Version 15 has **experimental** AmneziaWG support (`EXPERIMENTAL_AWG=true` with the kernel module on the host). For customers use [amneziawg.md](amneziawg.md) or an Xray panel behind relays.

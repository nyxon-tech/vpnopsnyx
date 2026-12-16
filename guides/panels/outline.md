# Outline Server runbook

**Source:** https://github.com/OutlineFoundation/outline-server (moved from Jigsaw-Code)
**Trust:** `verified`, `official`. **Licence:** Apache-2.0.
**Upstream activity:** server v1.13.0 (2026-11-19), last push 2026-12-16 (checked 2026-12-16).
**One line:** a Shadowsocks server with access keys, managed from the Outline Manager app or a small API.

- **Choose it** for a small group that needs the simplest possible setup.
- **Do not choose it** to sell plans. There is **no expiry date**, and quota is a rolling 30 days. Shadowsocks on a direct path is often detected and blocked in Iran.

## 1. Facts

| Item | Value |
|---|---|
| Dir | `/opt/outline`, state in `persisted-state/` |
| Containers | `shadowbox`, and `watchtower` |
| Admin secret | `/opt/outline/access.txt` holds `apiUrl` and `certSha256`. **The URL alone is full admin access** |
| Ports | random API port (TCP) and key port (TCP and UDP), unless you set them |

**`watchtower` updates the server by itself, every hour.** A server can change version without anyone touching it.

## 2. Install (reviewed)

```bash
curl -fsSLo /root/outline-install.sh https://raw.githubusercontent.com/OutlineFoundation/outline-apps/master/server_manager/install_scripts/install_server.sh
less /root/outline-install.sh
bash /root/outline-install.sh --hostname relay-a.example.com --api-port 8443 --keys-port 443
```

Use a **name** as the hostname, so you can move servers without new keys. Open the API port to admins only. The last lines of the output are the admin secret: do not paste them.

## 3. API

```bash
# root shell. Keeps the secret URL out of your history and your chat
API=$(sed -n 's/^apiUrl://p' /opt/outline/access.txt)
curl -sS -k -m 20 "$API/server" | python3 -m json.tool
curl -sS -k -m 20 "$API/access-keys" | python3 -m json.tool          # contains all customer keys
curl -sS -k -m 20 -X POST "$API/access-keys"
curl -sS -k -m 20 -X PUT -H 'Content-Type: application/json' "$API/access-keys/7/name" -d '{"name":"u1001"}'
curl -sS -k -m 20 -X PUT -H 'Content-Type: application/json' "$API/access-keys/7/data-limit" -d '{"limit":{"bytes":53687091200}}'
curl -sS -k -m 20 "$API/metrics/transfer"
curl -sS -k -m 20 -X DELETE "$API/access-keys/7"                     # impact: this key stops at once
```

- The certificate is self-signed. `-k` is fine on the server itself. A remote bot must pin `certSha256`.
- Limits are **bytes** over the **last 30 days**, not per calendar month and not for life.
- To stop a key for a while set its limit to 0 bytes. To sell 30 days, the bot must delete or limit the key itself.
- `PUT $API/server/hostname-for-access-keys` changes the name in **new** copies of the keys. Keys already given out keep the old one.

## 4. Backup, rollback

```bash
install -d -m 700 /root/backup
docker inspect --format '{{.Config.Image}} {{.Image}}' shadowbox > /root/backup/outline-image.txt
tar -czpf "/root/backup/outline-$(date +%Y%m%d).tgz" /opt/outline
```

Restore on a new host: install Docker, unpack to `/opt/outline`, run the installer with the same ports, then check that the key ids are the same **(verify in a test first)**. Move DNS after that. To hold a version, stop `watchtower` (`docker stop watchtower`), and then plan updates yourself.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Manager cannot reach the server | API port closed, or IP changed | `docker ps`, firewall | Open to your address |
| Keys connect, no data | Port filtered, or only TCP open | Test from another operator | Open UDP as well, or use a relay |
| One key stopped | 30-day limit reached | `metrics/transfer` | Raise the limit |
| Version changed at night | `watchtower` | `docker logs watchtower` | Section 4 |

## 6. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Direct use is the weak point. Put the key port behind a relay that forwards TCP and UDP, and set the relay name as the hostname before you create keys. For customers prefer VLESS with Reality or another protocol from [iran-filtering.md](../../references/iran-filtering.md).

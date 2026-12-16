# EylanPanel (OVPN Manager) notes

**Source:** https://github.com/eylandoo/openvpn_webpanel_manager (docs: https://eylanpanel.top)
**Trust:** `third-party`. **Licence:** proprietary, all rights reserved, paid with a short trial.
**Upstream activity:** push 2026-12-14, docs for 4.0.1 (checked 2026-12-16).
**One line:** a closed, paid panel for OpenVPN, AnyConnect (ocserv), L2TP, WireGuard and sing-box users with nodes and resellers.

- **Choose it** if you sell classic VPN protocols and accept a closed product with a licence check.
- **Do not choose it** if you need to read the code that runs as root, or if the service must survive the vendor going away.

This page is based on public docs. The software was not installed or reviewed here.

## 1. Facts

| Item | Value |
|---|---|
| OS | Ubuntu 22.04 on x86_64 only |
| Install | `vpn_manager.sh` from the repo, then the command `vpn_manager` |
| Database | SQLite or PostgreSQL |
| Paths, ports, services | Not published. Record them after install: `ss -lntup`, `systemctl list-units --type=service`, `vpn_manager` |

Before install: use a separate server, download the script, read it, and take a snapshot. It fetches closed binaries, so reading the script is only half of a review.

## 2. API

Header `X-API-KEY`. Base `/api/v1`.

```bash
B=https://panel.example.com
# operator writes /root/.ey-auth, mode 600:  X-API-KEY: <KEY>
curl -sS -m 20 -H @/root/.ey-auth "$B/api/v1/users/list_all"
curl -sS -m 20 -H @/root/.ey-auth -H 'Content-Type: application/json' -X POST "$B/api/v1/users" -d '{
  "username":"u1001","max_clients":2,"data_limit":50,"data_limit_unit":"GB",
  "activation_type":"flexible_days","expiry_days":30,"nodes":[1],"enable_openvpn":true}'
curl -sS -m 20 -H @/root/.ey-auth -X POST "$B/api/v1/users/u1001/reset_traffic"
curl -sS -m 20 -H @/root/.ey-auth "$B/api/v1/users/u1001/sub"
```

| Field | Meaning |
|---|---|
| `data_limit` with `data_limit_unit` | `GB` or `MB`. 0 or empty is unlimited |
| `activation_type` | `fixed_date` with `expiry_date_str` (`YYYY-MM-DD`), or `flexible_days` with `expiry_days`, which starts at first use |
| `nodes`, `wg_instances`, `singbox_inbounds` | An update **replaces** the whole list |

Other calls: `GET`, `PUT`, `DELETE /users/NAME`, `POST /users/NAME/toggle` and `/revoke`, `GET /nodes`, `GET /sub_admins`. `toggle` flips the state, so read first. A `PUT` with `reset_activation` resets traffic **and** the start time.

## 3. Backup and risk

- Use the product's backup **and** a provider snapshot. Test on a second server, and ask the vendor first if the licence allows it.
- Keep your own weekly export of `list_all` (name, quota, expiry). It is your way out if the licence server is down.
- The OpenVPN certificate authority lives on this server. Without it every customer needs a new file.

## 4. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

Same as [openvpn.md](openvpn.md#7-use-from-a-filtered-country): entry on a relay inside the country, carried to the exit through a tunnel. Check that the licence check works from the server's location before you pay.

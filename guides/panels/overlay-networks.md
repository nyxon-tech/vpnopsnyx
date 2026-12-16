# Overlay networks: Headscale and NetBird (short note)

**Checked:** 2026-12-16. These are **not** VPN sales panels. They join your own servers and laptops into one private network, so panels, databases and SSH need no public port.

| | [Headscale](https://github.com/juanfont/headscale) | [NetBird](https://github.com/netbirdio/netbird) |
|---|---|---|
| Trust | `verified`, `official` | `verified`, `official` |
| Licence | BSD-3-Clause | mixed, see the repo |
| Version | v0.29.8, push 2026-12-16 | v0.85.1, push 2026-12-16 |
| What | Your own control server for Tailscale clients | Complete product with web page, login and rules |
| Runs as | `.deb`, `/etc/headscale/config.yaml`, `headscale.service` | Docker Compose from `getting-started.sh` |
| Needs | One HTTPS name (`server_url`) | TCP 80 and 443, UDP 3478, a name, 2 GB RAM |

**Good use:** bind panel port, node API and database to the overlay address only.

**Rules:**

1. Keep a second way in (provider console, or SSH from one fixed address). If the control server or the overlay fails, you must not be locked out.
2. Do not route customer traffic through it.
3. Both use WireGuard. Between Iran and abroad the direct path is often blocked and falls back to a slow relay server, or fails. Do not make a relay depend on it to carry users. See [iran-filtering.md](../../references/iran-filtering.md).
4. Back up the control server's config and database. Without them every machine must join again.
5. Download a fixed release and read the script before you run it.

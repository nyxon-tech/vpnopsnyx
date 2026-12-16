# rathole Runbook

Small reverse proxy in Rust. Server on the relay, client on the exit, one token per service.

| | |
|---|---|
| Source | https://github.com/rathole-org/rathole (the old address `rapiz1/rathole` redirects there) |
| Trust | `verified`, `third-party`. Licence Apache-2.0 |
| Upstream activity | last push 2026-08-23. Latest **stable** release v0.5.0 from 2023-10-01; newer builds exist only as the moving pre-release `dev-latest` |
| Community installer | https://github.com/Musixal/Rathole-Tunnel, GPL-3.0, last push 2025-06-15. `third-party`, `high-impact`: it may change systemd, firewall state and `/etc/hosts`. Review it first |
| Choose it when | you want a low-memory reverse tunnel with Noise encryption and few ports |
| Do not choose it when | inbound TCP from abroad carries no data on the relay, or you need muxing over few connections ([backhaul.md](backhaul.md), [frp.md](frp.md)) |

## 1. Facts

| Item | Value |
|---|---|
| Binary | `/usr/local/bin/rathole` |
| Config | `/etc/rathole/NAME.toml`, mode 600 |
| Units | `ratholes@NAME` (server), `ratholec@NAME` (client) |
| Ports | control port of your choice (2333 in upstream examples) plus one `bind_addr` per service |
| Logs | `journalctl -u ratholes@NAME`; more detail with `RUST_LOG=debug` |
| Encryption | **none by default**. Turn on `noise` or `tls` |

## 2. Install on both hosts

```bash
cd "$(mktemp -d)"; V=v0.5.0
curl -fsSLO https://github.com/rathole-org/rathole/releases/download/$V/rathole-x86_64-unknown-linux-gnu.zip   # ARM: rathole-aarch64-unknown-linux-musl.zip
sha256sum *.zip                                   # v0.5.0 ships no checksum file: compare the hash from two networks, keep it
unzip *.zip && install -m 755 rathole /usr/local/bin/rathole
mkdir -p /etc/rathole && chmod 700 /etc/rathole
rathole --genkey                                  # prints a Noise private and public key: keep the private one secret
```

`dev-latest` ships `SHA256SUMS`, but the tag moves. If you use it, record the hash and install the same file on both ends.

## 3. Config for both ends, with Noise

Relay, `/etc/rathole/de.toml`:

```toml
[server]
bind_addr = "0.0.0.0:2333"
default_token = "REPLACE_WITH_TOKEN"
heartbeat_interval = 30

[server.transport]
type = "noise"
[server.transport.noise]
pattern = "Noise_NK_25519_ChaChaPoly_BLAKE2s"
local_private_key = "REPLACE_WITH_SERVER_PRIVATE_KEY"

[server.services.de_tcp]
bind_addr = "0.0.0.0:21001"

[server.services.de_wg]
type = "udp"
bind_addr = "0.0.0.0:25001"
```

Exit, `/etc/rathole/relay-a.toml`:

```toml
[client]
remote_addr = "203.0.113.10:2333"
default_token = "REPLACE_WITH_TOKEN"
heartbeat_timeout = 40

[client.transport]
type = "noise"
[client.transport.noise]
pattern = "Noise_NK_25519_ChaChaPoly_BLAKE2s"
remote_public_key = "REPLACE_WITH_SERVER_PUBLIC_KEY"

[client.services.de_tcp]
local_addr = "127.0.0.1:21001"

[client.services.de_wg]
type = "udp"
local_addr = "127.0.0.1:51820"
```

Service names must match on both ends. Keep `heartbeat_timeout` above `heartbeat_interval`. UDP services travel inside the TCP connection, so
they pass where UDP is filtered, with head-of-line delay.

Units, `/etc/systemd/system/ratholes@.service` on the relay. On the exit use `ratholec@.service` with `-c`:

```ini
[Unit]
Description=rathole server %i
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/rathole -s /etc/rathole/%i.toml
Restart=on-failure
RestartSec=5s
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

```bash
chmod 600 /etc/rathole/*.toml; systemctl daemon-reload
systemctl enable --now ratholes@de          # relay, first
systemctl enable --now ratholec@relay-a     # exit
```

## 4. Verify

```bash
journalctl -u ratholec@relay-a -n 30 --no-pager        # control channel established, per service
ss -Hltnp | grep rathole                               # relay: 2333 and each bind_addr
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

Run the loop from a third in-country server. Then make a real request through every service, and repeat after 24 hours.

## 5. Daily commands

| Task | Command | Impact |
|---|---|---|
| Add or remove a service | edit the file on both ends; rathole reloads **service** changes on its own | only that service |
| Change transport, token or control port | restart server, then client | all services of this pair drop. Rollback: old file, same order |
| Status | `systemctl status ratholes@de`, then the 20 requests | none |

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Client reconnects for ever | token, Noise key or pattern differs | both logs at `RUST_LOG=debug` | copy the values again through a pipe |
| Control channel up, service port closed on the relay | service name or type missing on one end | compare both files | same name and `type` |
| Connected, 0 bytes | data from abroad is dropped at the relay's datacenter | [iran-filtering.md](../../references/iran-filtering.md#1-signature-table) | relay-dialed method: [dnat.md](dnat.md), [gre.md](gre.md) |
| Config with `[transport.noise]` refused | binary built without that feature | release notes of the build | use the full build |
| Drops every 30 to 40 seconds | heartbeat values inverted | `heartbeat_*` on both ends | 30 on the server, 40 on the client |

## 7. Upgrade and rollback

Keep `/usr/local/bin/rathole.prev` and a dated copy of each TOML. To roll back: stop both units, restore the binary, the TOML and any changed
hosts or firewall entry, `systemctl daemon-reload`, start server then client, and test the old path again.

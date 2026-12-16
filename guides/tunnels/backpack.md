# BackPack Runbook

**Source:** https://github.com/AminMGMT/BackPack  
**Trust:** `verified`, `third-party`, `community`, `high-impact`. Licence AGPL-3.0
**Checked:** 2026-12-16, v2.0.0 (2026-11-20), last push 2026-12-16. The fleet lessons are from v1.x: see [Version 2.0.0](#version-200-what-changed)

BackPack is a Go tunnel engine for Iran-to-origin deployments. Upstream documents
reverse tunnels, direct layer-3 tunnels, multiple TCP/UDP/WebSocket/ICMP carriers,
transport fallback, health checks, managed servers, monitoring, and backup/restore.

| Choose it when | Do not choose it when |
|---|---|
| only ping passes (`xdi`); the exit must dial the relay; TCP is cut by DPI (`stealth`); loss needs repair (KCP with FEC) | DNAT or plain GRE passes and you need no encryption: they cost less CPU |

Field rules that override a guess, with numbers: [xDi setup](../../references/tunnels.md#12-backpack-direct-l3-and-xdi),
[reverse xDi and link survival](../../references/tunnels.md#15-reverse-xdi-exit-dials-relay-and-link-survival).

## Version 2.0.0: What Changed

| Item | v1.x | v2.0.0 |
|---|---|---|
| `[direct]` stream tunnel | worked | removed, the file is refused by name |
| `[l3]` carriers `udp`, `quic` | worked | removed |
| `[l3]` carrier `pck` | a TUN carrier with `local_ip`, `peer_ip`, `iface` | a port forwarder on the paqet engine: no interface, no ping across it. Both ends must run 2.0.0 or newer. The exit dials only its own addresses unless `pck_remote_targets = true` |
| `[l3]` carrier `xdi` | works | works, same keys |
| New | | `sni`, `spoof`, kernel `gre` and `ip6gre`, and a `[kernel]` engine (`fou-gre`, `xgre`, `gue-ipip`, `ipip`, `sit`). The kernel ones are **not** encrypted |

Consequence here: `scripts/node/bplink.sh` with `CARRIER=xdi` still fits. Its `CARRIER=pck` mode writes the old form, so use it only on v1.x binaries, or set up `pck` from the menu.
Before an upgrade run `grep -rnE '^\[direct\]|carrier *= *"(udp|quic|pck)"' /etc/backpack/`: every hit needs a new config first.

## Preflight

1. Record both servers, roles, routes, interfaces, ports, firewall rules, MTU, DNS,
   BackPack version, services, and an out-of-band management path.
2. Start with the Iran side for the documented reverse topology; confirm direction
   rather than assuming that product names imply client/server roles.
3. Treat security tokens, `backpack://` setup links, panel credentials, recovery
   codes, API tokens, TLS keys, Telegram settings, and backups as secrets.
4. Review the installer and pin a release when possible.

## Install Boundary

The upstream README currently documents this installer for both servers:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AminMGMT/BackPack/main/install.sh)
```

It is remote code execution. Download and inspect it first. Upstream states that
release archives are selected by architecture and checked against published SHA-256
values; independently record the selected version and checksum.

Pinned, and also the way for a relay that cannot reach GitHub (copy the folder with `scp`):

```bash
mkdir bp && cd bp; V=v2.0.0; B=https://github.com/AminMGMT/BackPack/releases/download/$V
for f in install.sh SHA256SUMS SHA256SUMS.sig backpack_linux_amd64.tar.gz; do curl -fsSLO "$B/$f"; done
sha256sum --ignore-missing -c SHA256SUMS; less install.sh
bash install.sh                                # uses the archive beside it
```

| Path or unit | What |
|---|---|
| `/usr/local/bin/backpack` | binary and menu |
| `/etc/backpack/NAME.toml` | one tunnel per file, holds the token: mode 600 |
| `backpack-NAME.service`, `backpack-monitor.service` | units |
| `/root/BackPack/backups` | backups, contain secrets |
| `/etc/backpack/update-health.json` | optional check that makes an update roll back when traffic does not pass |

## Configure And Verify

- Configure Iran before kharej for a reverse tunnel and use the same transport and token.
- Keep the tunnel port distinct from user-facing forwarded ports.
- Enable UDP forwarding only when the transported service requires it.
- Use the built-in Status, Health Check, Link Test, and tunnel metrics.
- Verify sockets and counters on both ends, then test the real application through
  every advertised TCP/UDP port. A connected control path alone is insufficient.
- For direct layer-3 mode, verify routes, source addresses, MTU, and management reachability.

**Reverse tunnel, TCP with encryption.** Relay (Iran), `/etc/backpack/de.toml`:

```toml
[server]
bind_addr = "0.0.0.0:8443"
transport = "tcpmux"
encryption = "stealth"
token = "REPLACE_WITH_LONG_RANDOM_TOKEN"
ports = ["21001=127.0.0.1:21001"]
accept_udp = false
```

Exit, the same file name:

```toml
[client]
remote_addr = "203.0.113.10:8443"
transport = "tcpmux"
encryption = "stealth"
token = "REPLACE_WITH_LONG_RANDOM_TOKEN"
connection_pool = 8
```

`encryption` must be equal on both ends. With `none`, the default, the token and the traffic are readable on the path: upstream says so itself.

**Reverse xDi over layer 3, the exit dials.** Exit: `mode = "dial"`. Relay: `mode = "listen"`:

```toml
# exit
[l3]
mode = "dial"
addr = "203.0.113.10:9000"
carrier = "xdi"
token = "REPLACE_WITH_LONG_RANDOM_TOKEN"
iface = "bp1"
local_ip = "10.10.1.2/30"
peer_ip = "10.10.1.1"
```

```toml
# relay
[l3]
mode = "listen"
addr = "0.0.0.0:9000"
carrier = "xdi"
token = "REPLACE_WITH_LONG_RANDOM_TOKEN"
iface = "bp1"
local_ip = "10.10.1.1/30"
peer_ip = "10.10.1.2"
ports = ["21001"]
```

`scripts/node/bplink.sh` writes these files and the unit. Instead of `ports` you can DNAT to `10.10.1.2`: [dnat.md](dnat.md). One dialed xDi link per exit host, and add links one at a time.

```bash
backpack check; backpack tunnel status NAME
bash scripts/node/bpstatus.sh                  # every link, peer loss, last handshake (run it on the host)
systemctl restart backpack-NAME                # cuts the users of this tunnel for some seconds
```

`scripts/local/bp_matrix.sh` tests relay and exit pairs before you build anything, and `scripts/node/bptest.sh` tests one pair.

## Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `handshake from ... did not authenticate` | tokens differ | both files | same token |
| Unit active, 100% peer loss | ICMP between this pair is filtered | plain ping both ways | reverse the direction, or another carrier |
| `connections to :PORT are being refused because the tunnel is not up yet` | no handshake yet | lines above it | fix the carrier first |
| Refuses to start after an update | `[direct]`, `udp` or `quic` in the file | log names the key | new config, or the old binary |
| GRE carrier: `the kernel has no gre support loaded` | module | `modprobe ip_gre` | load it at boot |
| Upload counted twice on xDi | `u32` iptables module missing, so the kernel answers each echo | log | install the kernel's extra modules |
| Dead links use CPU | retries | `bpstatus.sh` | disable the unit, do not leave it |

## Backup, Upgrade, And Rollback

Create and checksum a backup before changes; protect it because upstream backups may
contain tunnel configuration, panel settings, credentials, Telegram settings, TLS
material, and scheduled tasks. Preserve the previous binary, configuration, systemd
units, routes, and firewall state. On failure, stop new units, restore the recorded
state and prior release, reload systemd, and retest the original data path.

After v2.0.0 upstream supports updating one end at a time for `tcp`, `tcpmux`, `ws`, `wss`, `wsmux` and `wssmux`. For the others, update both ends in one window. Going from v1.x to 2.0.0 counts as a
migration: one spare pair first, 24 hours, then the rest.

# DNS And ICMP Carriers Runbook (last resort)

For outages, when TCP, UDP and kernel protocols are dead and only name resolution or ping still crosses the border. They keep a chat, an SSH session or a panel alive. They are not a product
for users.

| Tool | Carrier | Source, licence | Checked 2026-12-16 | Status |
|---|---|---|---|---|
| dnstt | DNS over UDP, DoT, DoH | bamsoftware.com/software/dnstt, mirror https://github.com/net2share/dnstt (CC0) | mirror last push 2026-01-24 | `verified`, `third-party` |
| VayDNS | same idea, newer, can talk to dnstt | https://github.com/net2share/vaydns (CC0) | v0.2.8, 2026-04-10 | `verified`, `community` |
| slipstream | QUIC in DNS, faster, several resolvers | https://github.com/EndPositive/slipstream (Apache-2.0) | v0.1.1 (2026-04-12), last push 2026-10-24 | `verified`, `community` |
| slipstream-rust | port of it | https://github.com/Mygod/slipstream-rust | **archived** 2026-08-28 | `deprecated` |
| iodine | IPv4 over DNS with a TUN device | https://github.com/yarrick/iodine (ISC) | v0.9.1 (2026-11-15) | `verified`, `third-party` |
| pingtunnel | TCP, UDP, SOCKS5 in ICMP echo | https://github.com/esrrhs/pingtunnel (MIT) | v3.1 (2026-10-26) | `verified`, `third-party` |
| icmptunnel | IP over ICMP | https://github.com/DhavalKapil/icmptunnel | no licence, last push 2022-04-12 | unmaintained |
| MasterDnsVPN | DNS with resolver balancing and duplication | https://github.com/masterking32/MasterDnsVPN (MIT) | last push 2026-11-18 | `community`. Its speed figures are its own |

For real traffic over ICMP use xDi ([backpack.md](backpack.md), [references section 15](../../references/tunnels.md#15-reverse-xdi-exit-dials-relay-and-link-survival)) or the reverse ICMP
mode of [wattunnel.md](wattunnel.md). They carry hundreds of Mbit where ping passes. Prepare everything here **before** an outage: names take time to spread, and the binaries cannot be downloaded then.

## 1. What passes? Read-only

```bash
ping -c 100 -i 0.2 198.51.100.20                                   # relay to exit; repeat exit to relay
dig +short +time=3 example.com @1.1.1.1; dig +short example.com     # direct DNS abroad; the local resolver
dig +tcp +short +time=3 example.com @8.8.8.8
curl -m 8 -sH 'accept: application/dns-json' 'https://cloudflare-dns.com/dns-query?name=example.com&type=A'   # DoH
R=$(openssl rand -hex 6); dig +short TXT $R.t.example.com           # after setup: does the question reach YOUR server? watch tcpdump there
```

If only the local resolver answers, use it as the carrier. It sends your queries abroad by itself. A national resolver that answers everything from a cache or a whitelist kills every DNS tunnel.

## 2. DNS delegation, for all DNS tools

| Record | Type | Value |
|---|---|---|
| `tns.example.com` | A | 198.51.100.20 |
| `t.example.com` | NS | `tns.example.com` |

Not proxied. `tns` must not be under `t`. Short names leave more room for data. Port 53 on the exit must be free: `ss -lunp 'sport = :53'` (often `systemd-resolved` on 127.0.0.53, which
does not block the public address).

## 3. dnstt or VayDNS, TCP over DNS

Exit:

```bash
umask 077; mkdir -p /etc/dnstt; cd /etc/dnstt
dnstt-server -gen-key -privkey-file server.key -pubkey-file server.pub       # copy server.pub to the relay
iptables -t nat -I PREROUTING -i eth0 -p udp --dport 53 -j REDIRECT --to-ports 5300
dnstt-server -udp :5300 -privkey-file /etc/dnstt/server.key t.example.com 127.0.0.1:22
```

Relay, pick one carrier:

```bash
dnstt-client -udp 10.0.0.2:53 -pubkey-file server.pub t.example.com 127.0.0.1:7000       # the local resolver's address
dnstt-client -doh https://dns.example.net/dns-query -pubkey-file server.pub t.example.com 127.0.0.1:7000
dnstt-client -dot dns.example.net:853 -pubkey-file server.pub t.example.com 127.0.0.1:7000
```

Then `ssh -p 7000 -D 127.0.0.1:1080 tun2@127.0.0.1` gives a SOCKS proxy. If answers get lost, start the server with `-mtu 512`: slower, but every resolver passes it. VayDNS uses named options
(`-domain t.example.com -upstream 127.0.0.1:22`, client `-listen 127.0.0.1:7000`), `-dnstt-compat` for mixed ends, and its idle and keepalive values must match on both ends.

## 4. slipstream

```bash
slipstream-server --dns-listen-port=53 --target-address=127.0.0.1:22 --domain=t.example.com           # exit
slipstream-client --tcp-listen-port=7000 --resolver=10.0.0.2:53 --domain=t.example.com                # relay
```

Upstream documents both `--resolver` and `--resolver-address`: check `--help` of your build **(verify)**. Straight to the exit's port 53 without a resolver, add `--congestion-control=bbr`. Release files
are named `slipstream-server-v0.1.1-linux-x86_64` and so on.

## 5. iodine

There is no Linux binary in the release: use the distribution package or build from source, with the same protocol version on both ends.

```bash
iodined -f -c -P REPLACE_WITH_PASSWORD 10.99.0.1 t.example.com          # exit. -c: accept clients whose address changes
iodine -f -r -P REPLACE_WITH_PASSWORD 10.0.0.2 t.example.com            # relay. -r: stay in DNS, do not try raw UDP
ping 10.99.0.1; ssh tun2@10.99.0.1
```

The link is not encrypted: run SSH or WireGuard in it. `-m 512` limits the answer size when a resolver cuts large ones.

## 6. pingtunnel 3

Version 3 changed the options: `-password` replaces the old `-key`, and encryption is on. Version 2 ends and guides do not fit.

Exit, `/etc/pingtunnel/server.json`, mode 600:

```json
{ "type": "server", "password": "REPLACE_WITH_LONG_PASSWORD", "encrypt": "chacha20", "icmp_listen": "0.0.0.0" }
```

```bash
pingtunnel -c /etc/pingtunnel/server.json                                                          # root
pingtunnel -type client -l 127.0.0.1:7000 -s 198.51.100.20 -t 127.0.0.1:22 -password REPLACE       # relay, TCP is the default
pingtunnel -type client -l 127.0.0.1:1080 -s 198.51.100.20 -socks5 -password REPLACE               # or SOCKS5
```

Optional on the exit: `sysctl -w net.ipv4.icmp_echo_ignore_all=1`, so the kernel does not answer too. Impact: monitors that ping this host will alarm. Rollback: set it to 0. The relay must be able to
send ping **out**. When only ping from abroad passes, no option of this tool reverses the direction: use reverse xDi.

## 7. Unit

```ini
[Unit]
Description=dnstt server (outage carrier)
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/dnstt-server -udp :5300 -privkey-file /etc/dnstt/server.key t.example.com 127.0.0.1:22
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Keep the server side enabled all the time on two exits. Start the client only for tests and outages. Run a monthly drill.

## 8. Expectations and failures

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| No query arrives at the exit | delegation, or a resolver that does not ask abroad | `dig NS t.example.com`; `tcpdump -ni any udp port 53` on the exit | records; other resolver |
| Queries arrive, no session | answer too large, or wrong key | server log, `-mtu 512` | lower the size |
| 1 to 50 kbit/s | resolver rate limit | several resolvers | normal. Text only: no images, no updates |
| Resolver blocks you after hours | unusual query volume | other resolver works | rotate, and use it sparingly |
| ICMP tunnel dies after heavy use | ping to that range gets cut, seen in the field after many ICMP links | plain ping from abroad | stop, and wait a day |

Opening port 53 invites reflection abuse. Allow only your resolver ranges when you know them, and do not run an open resolver there. Rollback: stop the units, delete the REDIRECT rule with `-D`, leave the DNS
records in place for the next time.

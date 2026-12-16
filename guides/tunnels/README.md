# Tunnel Runbooks: Choose, Build, Switch

A tunnel carries traffic from a relay inside a filtered country to an exit abroad. The measurements were collected in Iran; the method is the same everywhere. For country specifics read [Russian entry servers](russia-entry-relays.md) or [mainland and Hong Kong entries](china-relays.md). This page turns **measured facts** into a method. Then open one runbook. Every tunnel change needs two-sided
configuration capture, an out-of-band management path, verification through the transported application, and a timed rollback.

**Two rules that have no exception**

1. Every location keeps **at least two relays** at all times, also when you move load away from one. Never retire or switch the second-last path before the new one has passed section 4.
2. Put only **encrypted protocols** (VLESS with REALITY or TLS, Trojan, Hysteria2, WireGuard, SSH) inside unencrypted carriers such as DNAT, GRE, IPIP, VXLAN or phantun. Panels, databases and plain proxies never.

Words used here: **relay dials** means the relay opens the connection to the exit. **Exit dials** is a reverse tunnel.

## 1. Get the facts (10 minutes, changes nothing that is live)

Run for each relay and exit pair. One pair says nothing about another pair. Addresses: relay 203.0.113.10, exit 198.51.100.20.

| # | Fact | Command | Read it like this |
|---|---|---|---|
| F1 | ICMP, relay to exit and back | `ping -c 50 -i 0.2 198.51.100.20` on the relay; `ping -c 50 -i 0.2 203.0.113.10` on the exit | the two directions can differ. Ping says nothing about TCP |
| F2 | Bulk TCP, relay to exit | exit: `scripts/node/nettest.sh`. Relay: `curl -m 20 -o /dev/null -w '%{speed_download}\n' http://198.51.100.20:18888/100MB.bin` | above 1 MB/s passes. A connection with 0 bytes is a block, not a slow path |
| F3 | Upload, relay to exit | `iperf3 -s -1 -p 21099` on the exit, then `iperf3 -c 198.51.100.20 -p 21099 -t 15` on the relay | both directions must pass |
| F4 | Inbound from abroad | on the exit: `for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done \| sort \| uniq -c` | TCP connects but codes are `000`: the relay's data center drops data on flows from abroad |
| F5 | GRE, protocol 47 | `scripts/relay/gretest.sh` (temporary link). Watch with `tcpdump -ni any 'ip proto 47'` on the exit | per pair, and it can die later |
| F6 | UDP flows | 50 packets on one flow: [wireguard.md section 1](wireguard.md#1-test-udp-first) | exactly 3 arrive: per-flow allowance. An echo test of 1 to 3 packets lies |
| F7 | Is the exit's address blocked everywhere? | F2 from a second relay in **another** data center, and from a server abroad | fails from both relays and works from abroad: destination blacklist |
| F8 | Only DNS left? | `dig +short example.com @1.1.1.1; dig +short example.com` | for outages |

Scripts run over SSH: `ssh HOST 'bash -s' < scripts/node/nettest.sh`. F2 opens a temporary public test port on the exit (it removes itself), F5 creates a temporary link, and F2 and F3 move real data: avoid peak hours. The rest is read-only. Meaning of each pattern: [iran-filtering.md](../../references/iran-filtering.md#1-signature-table) and the
[three vantage points](../../references/iran-filtering.md#3-diagnostic-procedure-three-vantage-points).

## 2. Decision tree

```text
START
|
|-- Does the exit itself work from abroad?  no --> repair the exit. No tunnel helps.
|
|-- F2+F3 bulk TCP relay -> exit passes?
|     yes --> 1st DNAT            2nd GRE (if F5)        3rd Backhaul or rathole, exit dials (if F4)
|             one exit address takes heavy traffic from many users: spread it over several exits, blacklist risk
|     no
|     |
|     |-- F4 data passes on flows from abroad -> relay?
|     |     yes --> 1st Backhaul tcpmux, exit dials     2nd rathole or FRP      3rd BackPack stealth, or Xray VLESS reverse
|     |             (this also covers F7, a blacklisted exit address)
|     |     no
|     |     |
|     |     |-- F5 protocol 47 passes?
|     |     |     yes --> 1st GRE + DNAT to the peer    2nd IPIP or SIT         3rd WireGuard inside GRE
|     |     |     no
|     |     |     |
|     |     |     |-- F1 ping passes, at least exit -> relay?
|     |     |     |     yes --> 1st reverse xDi (BackPack)   2nd WatTunnel icmp, reverse   3rd paqet
|     |     |     |     no
|     |     |     |     |
|     |     |     |     |-- F6 50 of 50 UDP packets pass?
|     |     |     |     |     yes --> 1st WireGuard     2nd Hysteria2          3rd FOU or VXLAN
|     |     |     |     |     no
|     |     |     |     |     |
|     |     |     |     |     |-- does a CDN edge answer from the relay?
|     |     |     |     |     |     yes --> 1st wstunnel or XHTTP over the CDN (small traffic only, terms risk)
|     |     |     |     |     |     no  --> F8: dnstt or slipstream, for chat and SSH only.
|     |     |     |     |     |             Meanwhile take this relay out of DNS and use the other relays
```

| Special case | Try |
|---|---|
| TCP opens, then is cut after a few KB or after a TLS hello | a carrier that looks different: [paqet.md](paqet.md), BackPack `stealth`, [wstunnel.md](wstunnel.md), REALITY chain in [xray-reverse.md](xray-reverse.md) |
| 3 UDP packets, then nothing, and you need WireGuard | [phantun or udp2raw](udp2raw-kcptun.md), or WireGuard inside a TCP tunnel |
| 3 to 20% loss, nothing blocked | [hysteria2-tunnel.md](hysteria2-tunnel.md), BackPack KCP with FEC, [UDPspeeder](udp2raw-kcptun.md) |
| One flow from abroad gives about 1.4 Mbit/s | normal per-flow throttle. Use a pool of connections (Backhaul, rathole), do not judge by one flow |
| Relay reaches one foreign provider only | egress allow-list: put the exit there, or ask the operator about a foreign gateway hop |
| The relay got a new address | [tunnels.md section 17](../../references/tunnels.md#17-when-a-relay-gets-a-new-ip) |
| Tunnel is up, users are not served | [a wedged tunnel server](../../references/tunnels.md#20-a-tunnel-server-that-wedges-after-a-network-blip) before you change the method |
| You do not want to test by hand | `ctunnel conntest` ([ctunnel.md](ctunnel.md)) or BackPack's connection test, on a spare pair |

## 3. Comparison

"Blacklist" means that the exit's address is blocked as a destination from inside the country. "Inbound block" means that the relay's data center drops data on flows from abroad. CPU is for the relay, relative to the others.

| Method | Layer | Who dials | Carries | Encrypted | CPU | Survives inbound block | Survives blacklist | MTU or MSS | Best use |
|---|---|---|---|---|---|---|---|---|---|
| [DNAT (nftables)](dnat.md) | 3/4 | relay | TCP, UDP | no | lowest | yes | no | 1500, clamp MSS | default when TCP passes |
| [realm, socat, HAProxy, nginx](dnat.md) | 4 | relay | TCP, some UDP | no | low | yes | no | normal | health checks, no kernel NAT |
| [GRE, IPIP, SIT](gre.md) | 3 | either | IP | no | low | yes, if the protocol passes | sometimes | 1476, 1480, 1480 | many ports, DNAT to a peer |
| [FOU, GUE, VXLAN, Geneve](gre.md) | 3/2 in UDP | either | IP or Ethernet | no | low | only where UDP survives | no | about 1450 to 1472 | UDP passes, protocol 47 does not |
| [WireGuard](wireguard.md) | 3 in UDP | either | IP | yes | low to medium | only where UDP survives | if the exit dials | 1420, or 1280 to 1380 inside others | management, encrypted private link |
| [Backhaul](backhaul.md) | 4 | exit | TCP, UDP over TCP | only `wss` types | medium | no | yes | normal | proven pool of reverse connections |
| [rathole](rathole.md) | 4 | exit | TCP, UDP | optional TLS or Noise | low to medium | no | yes | normal | light reverse tunnel |
| [FRP](frp.md) | 4 | exit | TCP, UDP, HTTP | TLS | medium | no | yes | normal | many small services, dashboard |
| [BackPack](backpack.md) | 3 or 4 | either | TCP, UDP, IP | xDi and stealth yes, plain types and GRE no | high on ICMP | xDi yes | exit dials: yes | 1400 default | ping is all that passes |
| [WatTunnel](wattunnel.md) | 4 | either | TCP, UDP | yes | medium to high | ICMP yes | reverse: yes | 640 on ICMP | second ICMP option, bonding |
| [C-Tunnel](ctunnel.md) | 2, 3, 4 | either | all | depends on the method | varies | depends | exit dials: yes | varies | testing many methods, MikroTik |
| [paqet](paqet.md) | 4 in raw TCP | relay | TCP, UDP | yes | high | yes | no | 1350 | TCP connects but carries no data |
| [DaggerConnect](daggerconnect.md) | 4 | exit | TCP, UDP | depends | medium | no | yes | varies | only if you accept a closed binary |
| [SSH](ssh.md) | 4 | either | TCP | yes | medium | relay dials: yes | exit dials: yes | normal | management, emergency in 2 minutes |
| [GOST](gost.md) | 4 | either | TCP, UDP | per transport | medium | relay dials: yes | exit dials: yes | normal | unusual chains |
| [chisel](chisel.md) | 4 over WebSocket | either | TCP, UDP | yes (SSH inside) | medium | relay dials: yes | exit dials, or CDN | normal | quick HTTP-shaped tunnel |
| [wstunnel](wstunnel.md) | 4 over WebSocket | either | TCP, UDP | with `wss` | medium | relay dials: yes | exit dials, or CDN | normal | real TLS, works behind a CDN |
| [Hysteria2, TUIC](hysteria2-tunnel.md) | 4 over QUIC | relay | TCP, UDP | yes | high | only where UDP survives | no | automatic | lossy paths with open UDP |
| [udp2raw, phantun](udp2raw-kcptun.md) | helper under UDP | relay | UDP | udp2raw yes, phantun no | medium | yes | no | 1300, 1428 | keep WireGuard where UDP dies |
| [Xray, sing-box chain](xray-reverse.md) | 4 | either | TCP, UDP | yes | high, double encryption | relay dials: yes | exit dials (Xray): yes | normal | TLS that looks real |
| [CDN, cloudflared](cdn-tunnels.md) | 7 | both to the CDN | HTTP, WebSocket | to the CDN only | medium | yes | yes | normal | panels, rescue path. Terms risk |
| [strongSwan, OpenVPN, SoftEther](site-to-site.md) | 3 or 2 | either | IP, Ethernet | yes | medium | depends | exit dials: yes | 1380 | routers, existing setups |
| [dnstt, slipstream, iodine, pingtunnel](dns-icmp.md) | 7 or 3 | relay | TCP, little | varies | low | yes | through resolvers: yes | tiny | outage only |
| [Community projects](community.md) | | | | | | | | | trust note for each |

"Survives" describes the mechanism and what was seen in the field so far. Filtering changes: the test decides, not this table.

## 4. Universal switch procedure

Never repair the live path in place. Build beside it, then move.

| Step | Do | Pass when |
|---|---|---|
| 0. Capture | on both hosts: `nft list ruleset`, `iptables-save`, `ip -d link`, `ip route`, the tunnel configs, the unit files, versions. Copy them off the host. Check the second relay of this location now | files saved, the other relay serves users |
| 1. Build | new carrier on a **spare port** (example 21901) or a new interface name. Own unit, own config. Touch nothing that is live | process up on both ends |
| 2. Test 20 times | from a **third in-country server**, not from the relay itself: the loop below. Then a 100 MB download, and a 5-minute transfer | 20 of 20, and no stall |
| 3. Arm a rollback | `systemd-run --on-active=10min --unit=undo-switch /root/undo.sh`. `undo.sh` puts the old rule back. Run it once by hand before you rely on it | timer listed |
| 4. Move | change one relay, one location: the DNAT target, or the port that the new carrier listens on. Not DNS and not the panel | the loop on the **real** port: 20 of 20 |
| 5. Watch | real users and bytes on the exit for 10 minutes: `scripts/node/realuse.sh` | users come back, then `systemctl stop undo-switch.timer` |
| 6. Keep the old path | leave it configured for at least 24 hours, without traffic. Exception: dead xDi links burn CPU, so stop those | |
| 7. Re-check after 24 hours | the same loop, at peak time. Many paths die within hours | 20 of 20, then do the next relay |
| 8. Clean up | disable the old unit, delete its rules, close its port, write down the final state | `ss -lntup` shows only what you expect |

```bash
P=21901; R=203.0.113.10        # run on a third server in the same country
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:$P:$R https://www.example.com:$P/; done | sort | uniq -c
```

A REALITY inbound answers with the code of its cover site (200, 301, 403 and so on). `000` is a failure. For more pairs at once: `scripts/relay/data_matrix.sh`.

| Impact | Moving a port cuts the open connections of that port's users; clients reconnect in seconds |
|---|---|
| Rollback | `/root/undo.sh`, or start the old unit again |

Traps that make a test lie: a request from the relay to its own public address skips PREROUTING, so it does not test DNAT; a laptop on a VPN is a foreign source; ping is not data. More in
[pitfalls](../../references/iran-filtering.md#5-measurement-pitfalls) and [test vantage points](../../references/tunnels.md#11-test-vantage-point-and-evidence-limits).

## 5. Where the field lessons are

| Subject | Section |
|---|---|
| DNAT mode, weighted splits, dead legs | [6](../../references/tunnels.md#6-dnat-relay-mode-nftables), [23](../../references/tunnels.md#23-weighted-splits-in-nftables-forms-that-load-and-what-a-dead-leg-costs) |
| GRE that dies one pair at a time, persistent GRE | [22](../../references/tunnels.md#22-gre-links-that-die-one-pair-at-a-time), [16](../../references/tunnels.md#16-persistent-gre-relay-links) |
| Reverse xDi | [15](../../references/tunnels.md#15-reverse-xdi-exit-dials-relay-and-link-survival) |
| Same-token move, coordinated restart | [4](../../references/tunnels.md#4-moving-a-tunnel-client-to-another-server-same-token), [5](../../references/tunnels.md#5-coordinated-restart-of-a-relay-tunnel) |
| Failover paths, retiring links | [21](../../references/tunnels.md#21-failover-paths-live-rule-changes-and-retiring-links) |
| Several services on port 443 | [18](../../references/tunnels.md#18-sharing-port-443-between-services-sni-router) |
| Relay CPU, conntrack, quota | [capacity.md](../../references/capacity.md) |

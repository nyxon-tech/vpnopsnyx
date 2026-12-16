# Kernel Tunnels Runbook: GRE, GRE6, IPIP, SIT, FOU, GUE, VXLAN, Geneve, L2TPv3, EoIP

Point-to-point links made by the Linux kernel. No daemon, almost no CPU, **no encryption**. Put only already encrypted VPN traffic inside.

| | |
|---|---|
| Source | Linux kernel and iproute2, manual pages [ip-link(8)](https://man7.org/linux/man-pages/man8/ip-link.8.html), [ip-fou(8)](https://man7.org/linux/man-pages/man8/ip-fou.8.html), [ip-l2tp(8)](https://man7.org/linux/man-pages/man8/ip-l2tp.8.html), read 2026-12-16 |
| Trust | `verified`, `official` for the kernel tools |
| Community manager | https://github.com/Azumi67/6TO4-GRE-IPIP-SIT, GPL-3.0, last push 2025-07-31. `third-party`, `community`; its README says it is for education. Inspect the scripts before running them |
| Choose it when | your test shows the protocol passes between these two addresses. GRE is then the best carrier: fast, and 1% CPU where ICMP carriers used 60% |
| Do not choose it when | the test fails, an end is behind NAT (except UDP types), or the payload is not encrypted |

Field measurements: [references/tunnels.md](../../references/tunnels.md) sections 8, 13, 14, 16, 17 and 22.

## 1. What Iranian datacenters block

`operator-observed`, 2026. The answer is per datacenter, then per relay-exit pair, and it changes.

| Type | On the wire | Seen in the field |
|---|---|---|
| GRE | IP protocol 47 | open from one datacenter to every exit at 150 to 540 Mbit; fully blocked from another; blocked after an IP change at a third; dies one pair at a time |
| SIT, 6to4 | IP protocol 41 | blocked on three networks that were tested |
| IPIP | IP protocol 4 | provider-specific, test it |
| GRE6, ip6tnl | IPv6 next header 47, 41 or 4 | needs working native IPv6 on both ends. Worth a test when IPv4 is dead |
| FOU, GUE, VXLAN, Geneve, L2TPv3 over UDP | UDP | only where UDP flows survive. Under the per-flow allowance the first 3 packets pass, then nothing |
| L2TPv3 over IP | IP protocol 115 | rare, test it |
| EoIP | IP protocol 47 | same fate as GRE |

"Our datacenter supports GRE" says nothing about capacity or about your pair. Ping of the public address says nothing about protocol 47.

## 2. Record first

```bash
ip -br a; ip r; ip rule; ip -d link show type gre; ip -d link show type ipip; ip fou show; ip l2tp show tunnel
nft list ruleset > /root/nft.before; iptables-save > /root/ipt.before; sysctl net.ipv4.ip_forward
```

Write down public addresses, interface names, routes, MTU and the provider's statement on protocols. Keep an out-of-band console open.

## 3. Test before you build

[gretest.sh](../../scripts/relay/gretest.sh) makes temporary GRE and SIT links that delete themselves after 15 minutes. For one other type,
by hand, use the commands of section 4 with a name like `tst0` and a timer that removes it:

```bash
systemd-run --on-active=15min ip link del tst0
```

Then measure, on both ends:

```bash
ping -c 50 -i 0.2 TUNNEL_PEER                       # must be near 0% from BOTH ends
ping -M do -s 1448 -c 3 TUNNEL_PEER                 # GRE: 1448 + 28 = 1476. Must pass
timeout 10 tcpdump -ni any 'ip proto 47 and host 203.0.113.10' -c 5
iperf3 -s -1 -B 10.90.0.2                           # exit
iperf3 -c 10.90.0.2 -t 10; iperf3 -c 10.90.0.2 -R -t 10   # relay, both directions
```

One exact low speed in every run means a rate limit on that protocol.

## 4. Commands for both ends

Run the same lines on both ends with the two addresses swapped. Relay: `L=203.0.113.10 R=198.51.100.20 A=10.90.0.1/30`. Exit:
`L=198.51.100.20 R=203.0.113.10 A=10.90.0.2/30`.

```bash
# GRE
ip link add gde type gre local $L remote $R ttl 255
ip addr add $A dev gde; ip link set gde mtu 1476 up

# GRE with a key: a second tunnel between the same two addresses. Same key on both ends
ip link add gde2 type gre local $L remote $R ttl 255 key 42
ip addr add $A dev gde2; ip link set gde2 mtu 1472 up

# IPIP
ip link add ide type ipip local $L remote $R ttl 255
ip addr add $A dev ide; ip link set ide mtu 1480 up

# SIT: carries IPv6 inside IPv4. Give it fd00:90::1/64 and fd00:90::2/64
ip link add sde type sit local $L remote $R ttl 255
ip -6 addr add $A6 dev sde; ip link set sde mtu 1480 up

# GRE6: GRE over native IPv6, IPv4 inside. L6 and R6 are public IPv6 addresses
ip link add g6de type ip6gre local $L6 remote $R6 hoplimit 64 encaplimit none
ip addr add $A dev g6de; ip link set g6de mtu 1456 up

# FOU: IPIP in UDP. Same port on both ends makes one symmetric flow
modprobe fou; ip fou add port 5555 ipproto 4
ip link add fde type ipip local $L remote $R ttl 255 encap fou encap-sport 5555 encap-dport 5555
ip addr add $A dev fde; ip link set fde mtu 1472 up

# GUE: one receive port for several inner protocols
modprobe fou; ip fou add port 5556 gue
ip link add ude type gre local $L remote $R ttl 255 encap gue encap-sport 5556 encap-dport 5556
ip addr add $A dev ude; ip link set ude mtu 1464 up

# VXLAN: Ethernet in UDP. State dstport: the Linux default is 8472, the standard one is 4789
ip link add vde type vxlan id 42 local $L remote $R dstport 4789
ip addr add $A dev vde; ip link set vde mtu 1450 up

# Geneve: UDP 6081 by default
ip link add nde type geneve id 42 remote $R dstport 6081
ip addr add $A dev nde; ip link set nde mtu 1450 up
```

L2TPv3 has separate ids for each end, so the two sides differ:

```bash
# relay
ip l2tp add tunnel tunnel_id 10 peer_tunnel_id 20 encap udp local 203.0.113.10 remote 198.51.100.20 udp_sport 1701 udp_dport 1701
ip l2tp add session name l2de tunnel_id 10 session_id 1 peer_session_id 2
ip addr add 10.90.0.1/30 dev l2de; ip link set l2de mtu 1446 up
# exit
ip l2tp add tunnel tunnel_id 20 peer_tunnel_id 10 encap udp local 198.51.100.20 remote 203.0.113.10 udp_sport 1701 udp_dport 1701
ip l2tp add session name l2rel tunnel_id 20 session_id 2 peer_session_id 1
ip addr add 10.90.0.2/30 dev l2rel; ip link set l2rel mtu 1446 up
```

Use `encap ip` and drop the port options for protocol 115. `modprobe l2tp_eth`, and `l2tp_ip` for the IP form.

**EoIP** is MikroTik's Ethernet over GRE. Mainline Linux has no `eoip` link type. Use it only when one end is RouterOS, through a userspace
engine such as the one in [ctunnel.md](ctunnel.md). Between two Linux hosts use GRE, or `gretap` if you need Ethernet.

**IPv4 users over SIT.** SIT moves IPv6 packets. Either run a TCP forwarder on the relay that dials `[fd00:90::2]:21001`
([dnat.md](dnat.md), realm), or put an `ip6tnl` with `mode ipip6` on top, MTU 1440.

## 5. MTU table

Underlay 1500, options as written above. Subtract the same amount when the path itself is smaller.

| Encapsulation | Overhead | MTU | TCP MSS inside (IPv4) |
|---|---|---|---|
| GRE | 24 | 1476 | 1436 |
| GRE with key | 28 | 1472 | 1432 |
| IPIP, SIT | 20 | 1480 | 1440 for IPIP |
| ip6tnl over SIT | 60 | 1440 | 1400 |
| GRE6, `encaplimit none` / default | 44 / 52 | 1456 / 1448 | 1416 / 1408 |
| ip6tnl, `encaplimit none` / default | 40 / 48 | 1460 / 1452 | 1420 / 1412 |
| FOU + IPIP | 28 | 1472 | 1432 |
| FOU + GRE, GUE + IPIP | 32 | 1468 | 1428 |
| GUE + GRE | 36 | 1464 | 1424 |
| VXLAN, Geneve without options | 50 | 1450 | 1410 |
| GRETAP | 38 | 1462 | 1422 |
| EoIP | 42 | 1458 | 1418 |
| L2TPv3 over UDP / over IP, default l2spec, no cookie | 54 / 42 | 1446 / 1458 | 1406 / 1418 |

Always clamp on the relay: `tcp flags syn tcp option maxseg size set rt mtu` in a forward chain. [dnat.sh](../../scripts/relay/dnat.sh) does it.

## 6. Make it persistent

GRE: use [greunit.sh](../../scripts/relay/greunit.sh). It writes a oneshot unit `gre-NAME.service`.

```bash
ssh RELAY 'N=gde LOCAL=203.0.113.10 REMOTE=198.51.100.20 ADDR=10.90.0.1/30 bash -s' < scripts/relay/greunit.sh
ssh EXIT  'N=grel LOCAL=198.51.100.20 REMOTE=203.0.113.10 ADDR=10.90.0.2/30 bash -s' < scripts/relay/greunit.sh
```

Any other type, same pattern. Example for FOU, `/etc/systemd/system/ktun-fde.service`:

```ini
[Unit]
Description=FOU link fde
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStartPre=-/sbin/modprobe fou
ExecStartPre=-/sbin/ip link del fde
ExecStartPre=-/sbin/ip fou del port 5555
ExecStart=/sbin/ip fou add port 5555 ipproto 4
ExecStart=/sbin/ip link add fde type ipip local 203.0.113.10 remote 198.51.100.20 ttl 255 encap fou encap-sport 5555 encap-dport 5555
ExecStart=/sbin/ip addr add 10.90.0.1/30 dev fde
ExecStart=/sbin/ip link set fde mtu 1472 up
ExecStop=/sbin/ip link del fde
ExecStop=/sbin/ip fou del port 5555

[Install]
WantedBy=multi-user.target
```

Open the protocol for the peer only, on each end. In a ruleset with a drop policy, GRE needs `ip protocol gre ip saddr PEER accept`; in
iptables `-p 47 -s PEER -j ACCEPT`. If the host drops sources in the `raw` table, add the peer to its **persistent** allowlist too.

## 7. Send user traffic through it

Point the relay's public port at the exit's tunnel address, with masquerade:

```bash
ssh RELAY 'MAP="21001:10.90.0.2" DRYRUN=1 bash -s' < scripts/relay/dnat.sh    # review
ssh RELAY 'MAP="21001:10.90.0.2" bash -s' < scripts/relay/dnat.sh             # apply
```

Xray on the exit must listen on all addresses or on the tunnel address. Details: [dnat.md](dnat.md).

## 8. Daily check and repair

```bash
ping -c 20 -i 0.2 -W 1 10.90.0.2            # from the relay, then 10.90.0.1 from the exit
ip -s link show dev gde                     # TX grows, RX does not: nothing comes back
systemctl restart gre-gde                   # impact: this link's users drop for a moment; DNAT rules stay
```

Restart one end, check from both, then restart the other. `UP` and `active` are always shown, also on a dead link. Do not call a link healthy
from them: use real requests through **this leg only**.

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| `File exists` on create | another GRE with the same local, remote and key | `ip -d link show type gre` | delete the test link, or use another key |
| `UP`, 100% loss both ways | protocol dropped on this route | `tcpdump ip proto 47` on the far end shows nothing | move the leg: [section 22](../../references/tunnels.md#22-gre-links-that-die-one-pair-at-a-time) |
| Ping from one end only | one-sided state | ping from both | restart one end, then the other |
| First 3 pings pass, then silence (FOU, VXLAN) | per-flow UDP allowance | 50 pings | not usable here; GRE or TCP carrier |
| Small requests work, pages hang | MTU | `ping -M do -s` | table in section 5, MSS clamp |
| Ping fine, ports closed | no masquerade, `ip_forward=0`, or the exit's firewall | `nft list ruleset` counters | [dnat.md](dnat.md) |
| Link dead after the provider changed an address | old `local` or `remote` | `systemctl cat gre-gde` | update both ends, then re-test the protocol |
| The same low speed in every test | protocol 47 is rate limited | `iperf3` over GRE against direct TCP | move to another pair or type |

## 9. Rollback

```bash
systemctl disable --now gre-gde && rm /etc/systemd/system/gre-gde.service && systemctl daemon-reload
systemctl disable --now relay-dnat          # only if you added it in section 7; users of these ports lose the path
```

Delete only the interfaces, routes and rules you created. Restore the saved forwarding value and the previous persistent network files. Test
the original public route. Never flush a whole firewall on a remote host.

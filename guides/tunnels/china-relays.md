# Relays for customers in mainland China

From an entry that Chinese networks reach well (a mainland host, a private line, or Hong Kong) to a landing server abroad. Checked 2026-12-16.

| | |
|---|---|
| Building blocks | [dnat.md](dnat.md) (nftables, realm v2.9.6, HAProxy), [gost.md](gost.md) (v3.3.3), [README.md](README.md) (decision tree and switch procedure) |
| Use it when | the direct route is bad at night or blocked often, and you want to change addresses without touching the landing server |
| Do not use it when | a direct server with a good return route does the job. Each entry adds cost, one more failure and, in the mainland, legal risk |
| Read first | [legal facts](../../references/china-filtering.md#9-legal-facts-an-operator-must-know). Selling cross-border forwarding from a mainland host without a licence is not allowed, and since April 2026 many such entries were closed without notice |

Names used here: `entry-ct` 203.0.113.10, `entry-cu` 203.0.113.20, `entry-cm` 203.0.113.30 (entries), `land-hk` 198.51.100.20 and `land-jp` 198.51.100.21 (landing servers), private line addresses 10.80.0.1 and 10.80.0.2.

## Contents
1. Which shape
2. Plain forwarding
3. TLS tunnel between entry and landing
4. Private line (IPLC, IEPL)
5. Several entries: DNS with a split by carrier
6. Forwarding panels
7. Tests, switch and rollback
8. When the entry is shut down
9. Troubleshooting

## 1. Which shape

| Shape | Crosses the border filter? | What may run inside | Quality | Main risk |
|---|---|---|---|---|
| Hong Kong or Japan entry, forward to the landing | yes, from the customer to the entry | only protocols that survive the GFW by themselves | depends on the return route of the entry | entry address gets blocked |
| Mainland entry, plain forwarding to the landing | yes, from the entry to the landing | same. The filter sees the customer's protocol on that part | good first mile for all carriers when the entry is multi-line | the pair entry and landing gets blocked, the host closes the entry |
| Mainland entry, TLS tunnel to the landing | yes, but it sees only the tunnel | anything that is encrypted | same | one long fat TLS flow looks odd. Certificate and name must be clean |
| Private line | no | Shadowsocks 2022 is fine here | best, stable at night | price, law, the line ends without notice |

Rules for all shapes:

1. At least **two** entries per location, in different networks. Never take the last one out.
2. The landing accepts the service port **only** from the entries. Then nobody can probe it.
3. An entry holds no keys of the customer protocol. It only forwards. A seized or stolen entry then shows addresses and volume, not content.
4. No panel and no database on a mainland host.
5. The host name that the customer connects to may not be a web site name on a mainland host without a filing. Hosts check `Host` and SNI and cut unfiled names.

## 2. Plain forwarding

### Entry: nftables

`/etc/nftables-relay.nft`:

```nft
table ip cn_relay {
  chain pre {
    type nat hook prerouting priority dstnat; policy accept;
    tcp dport 21001 counter dnat to 198.51.100.20:21001
    udp dport 21001 counter dnat to 198.51.100.20:21001
  }
  chain post {
    type nat hook postrouting priority srcnat; policy accept;
    ip daddr 198.51.100.20 meta l4proto { tcp, udp } th dport 21001 counter masquerade
  }
  chain mss {
    type filter hook forward priority mangle; policy accept;
    tcp flags syn tcp option maxseg size set rt mtu
  }
}
```

```bash
printf 'net.ipv4.ip_forward=1\nnet.netfilter.nf_conntrack_max=1048576\n' > /etc/sysctl.d/99-cn-relay.conf
modprobe nf_conntrack; sysctl --system >/dev/null
{ echo 'table ip cn_relay'; echo 'delete table ip cn_relay'; cat /etc/nftables-relay.nft; } > /run/cn.nft
nft -c -f /run/cn.nft && nft -f /run/cn.nft && nft list table ip cn_relay
```

Boot unit, weights and the script version: [dnat.md](dnat.md#3-nftables). Rollback: `nft delete table ip cn_relay`.

### Landing: accept only the entries

```nft
table inet landing_guard {
  set entries { type ipv4_addr; elements = { 203.0.113.10, 203.0.113.20, 203.0.113.30 } }
  chain input {
    type filter hook input priority filter - 10; policy accept;
    meta l4proto { tcp, udp } th dport 21001 ip saddr @entries counter accept
    meta l4proto { tcp, udp } th dport 21001 counter drop
  }
}
```

Impact: every customer who still uses the landing directly is cut. Look at the live sources first with `ss -Htn state established '( sport = :21001 )'`. Rollback: `nft delete table inet landing_guard`.

### The same with realm

Userspace, easier to read, resolves a host name, can send the customer address. Install as in [dnat.md](dnat.md#5-realm). Entry, `/etc/realm/relay.toml`:

```toml
[log]
level = "warn"
output = "stdout"

[network]
no_tcp = false
use_udp = true
tcp_timeout = 5
udp_timeout = 60

[[endpoints]]
listen = "0.0.0.0:21001"
remote = "198.51.100.20:21001"
extra_remotes = ["198.51.100.21:21001"]
balance = "iphash: 3, 1"
```

`iphash` keeps one customer on one landing server, which matters for logins of banks and shops. `extra_remotes` is a split, not a health check: a dead landing takes its share of the connections down. Both servers must have the same inbound and keys.

### Inbound on the landing

The customer's client speaks to the landing through the forward, so the inbound is the normal one: [vless-reality.md](../direct/vless-reality.md) or [hysteria2-tuic.md](../direct/hysteria2-tuic.md). Two changes:

- In the subscription the address is the **entry**, port 21001, and the SNI stays the name of the inbound.
- QUIC through a forward works, but the address of the customer is lost, and device limits count the entry as one device.

## 3. TLS tunnel between entry and landing

When the filter blocks the customer protocol on the part from the entry to the landing, hide it in one TLS carrier. Install gost on both ends: [gost.md](gost.md#2-install-on-both-hosts).

Use a real name that points to the landing, with a public certificate, and a small web site on 443 of the same host. A self-signed certificate on a foreign address is one more odd sign.

**Landing**, `/etc/gost/gost.yml`:

```yaml
services:
- name: carrier
  addr: ":8443"
  handler:
    type: relay
    auth: { username: "entry-ct", password: "REPLACE_LONG_RANDOM" }
  listener:
    type: tls
    tls:
      certFile: /etc/gost/fullchain.pem
      keyFile: /etc/gost/privkey.pem
```

**Entry**, `/etc/gost/gost.yml`:

```yaml
services:
- name: hk-21001-tcp
  addr: ":21001"
  handler: { type: tcp, chain: to-hk }
  listener: { type: tcp }
  forwarder:
    nodes:
    - { name: inbound, addr: "127.0.0.1:21001" }
- name: hk-21001-udp
  addr: ":21001"
  handler: { type: udp, chain: to-hk }
  listener: { type: udp }
  forwarder:
    nodes:
    - { name: inbound-udp, addr: "127.0.0.1:21001" }
chains:
- name: to-hk
  hops:
  - name: hop-0
    nodes:
    - name: land-hk
      addr: 198.51.100.20:8443
      connector:
        type: relay
        auth: { username: "entry-ct", password: "REPLACE_LONG_RANDOM" }
      dialer:
        type: tls
        tls: { secure: true, serverName: tun.example.com }
```

- `127.0.0.1:21001` is resolved **on the landing**. The inbound there can listen on localhost only.
- `secure: true` checks the certificate. Without it anyone on the path can be the landing.
- The relay handler connects to **any** target for a caller with the password. Limit port 8443 to the entries with the guard of section 2, and use one password per entry.
- UDP inside TCP is fine for DNS and calls, bad for games and for QUIC at high speed. Send QUIC protocols over plain forwarding or a private line.
- Multiplexed types (`mtls`, `mwss`) save handshakes and share one lost packet among all customers. Start with `tls`.
- Service file, restart rules: [gost.md](gost.md#6-service). Both ends: `chmod 600 /etc/gost/gost.yml`.

Alternatives with a runbook here: [wstunnel.md](wstunnel.md) behind a web server, [hysteria2-tunnel.md](hysteria2-tunnel.md) over UDP, [rathole.md](rathole.md) when the landing must dial out, [xray-reverse.md](xray-reverse.md).

Fully encrypted carriers without a TLS or HTTP start (Shadowsocks, raw "encrypted" modes of tunnel tools) match [the GFW rule](../../references/china-filtering.md#21-fully-encrypted-traffic-m). Do not use them over the border.

## 4. Private line (IPLC, IEPL)

The seller gives you one of these:

| You get | What it is | Configuration |
|---|---|---|
| Two servers with an internal address | a real or shared line between them | forward to the internal address, below |
| One mainland NAT machine with a port range and "the other side" reachable | NAT share of a line | you choose a port out of the range. The public side is the seller's |
| Only a forwarding panel account | a resold port | section 6. You control nothing, plan an exit |

Two servers, line addresses 10.80.0.1 (entry) and 10.80.0.2 (far end). On the entry:

```nft
table ip cn_iepl {
  chain pre {
    type nat hook prerouting priority dstnat; policy accept;
    iifname "eth0" tcp dport 21001 counter dnat to 10.80.0.2:21001
    iifname "eth0" udp dport 21001 counter dnat to 10.80.0.2:21001
  }
  chain post {
    type nat hook postrouting priority srcnat; policy accept;
    ip daddr 10.80.0.2 counter masquerade
  }
  chain mss {
    type filter hook forward priority mangle; policy accept;
    tcp flags syn tcp option maxseg size set rt mtu
  }
}
```

On the far end either the inbound itself listens on 10.80.0.2, or it forwards once more to `land-jp`:

```nft
table ip cn_iepl_out {
  chain pre {
    type nat hook prerouting priority dstnat; policy accept;
    ip daddr 10.80.0.2 tcp dport 21001 counter dnat to 198.51.100.21:21001
    ip daddr 10.80.0.2 udp dport 21001 counter dnat to 198.51.100.21:21001
  }
  chain post {
    type nat hook postrouting priority srcnat; policy accept;
    ip daddr 198.51.100.21 counter masquerade
  }
}
```

- Protocol inside: Shadowsocks 2022 is light and enough, because no border filter reads the line. The part from the customer to the entry is inside the country, but carriers and the host can still see it, so it stays encrypted.
- Verify that it **is** a line: `mtr -rwzbc 50 10.80.0.2` shows one or two hops and the same latency at 21:30. Shanghai to Tokyo around 30 ms, Shenzhen to Hong Kong below 10 ms. Public carrier hops in the middle mean a tunnel over the public net.
- Check the MTU: `ping -M do -s 1372 10.80.0.2`, then go up.
- Contract: bandwidth both ways, hours of support, refund when the authorities close the line, and who is named as the user.
- Never let the line be the only path. Keep a direct UDP node and a Hong Kong entry in the same subscription.

## 5. Several entries: DNS with a split by carrier

Goal: a China Telecom customer lands on the Telecom entry, a Mobile customer on the Mobile entry. Three ways, from simple to complex.

**A. Three names, the client decides.** Put all entries in the subscription and let a group pick by test. No DNS magic, works with every provider. For mihomo:

```yaml
proxy-groups:
  - name: HK-auto
    type: url-test
    proxies: [HK-CT, HK-CU, HK-CM]
    url: https://www.gstatic.com/generate_204
    interval: 300
    tolerance: 50
    lazy: true
  - name: HK-safe
    type: fallback
    proxies: [HK-auto, HK-direct-udp]
    url: https://www.gstatic.com/generate_204
    interval: 180
```

**B. One name, a DNS service with carrier lines.** Alibaba Cloud DNS offers Telecom, Unicom, Mobile and education network as lines, also in the free edition ([documentation](https://help.aliyun.com/zh/dns/pubz-intelligent-analysis)). Huawei Cloud has them too, with the order custom, carrier, region, default. The international editions of some Chinese services lack carrier lines, so test before you move the zone (verify). Accounts need an identity check: think about what that means for you.

| Name | Line | Record | TTL |
|---|---|---|---|
| `hk.example.com` | default | 203.0.113.10 and 203.0.113.20 | 60 to 600, the edition sets the minimum |
| `hk.example.com` | China Telecom | 203.0.113.10 | |
| `hk.example.com` | China Unicom | 203.0.113.20 | |
| `hk.example.com` | China Mobile | 203.0.113.30 | |

**Always keep the default line.** Broadnet, small providers, campus networks and travellers fall into it. Put the entry there that works for everyone.

**C. Your own name servers with views.** Two servers with BIND and the carrier lists of [gaoyifan/china-operator-ip](https://github.com/gaoyifan/china-operator-ip) (MIT, updated daily):

```bash
set -e; cd /var/lib && git clone --depth 1 -b ip-lists https://github.com/gaoyifan/china-operator-ip.git
for c in chinanet unicom cmcc; do
  { echo "acl \"$c\" {"; sed -E 's/[[:space:]]*$/;/' "/var/lib/china-operator-ip/$c.txt"; echo '};'; } > "/etc/bind/acl-$c.conf"
done
named-checkconf && rndc reconfig
```

`/etc/bind/named.conf.local`. With views **every** zone must be inside a view:

```text
include "/etc/bind/acl-chinanet.conf";
include "/etc/bind/acl-unicom.conf";
include "/etc/bind/acl-cmcc.conf";

view "ct" { match-clients { chinanet; }; recursion no;
  zone "nodes.example.com" { type primary; file "/etc/bind/zones/nodes.ct"; }; };
view "cu" { match-clients { unicom; }; recursion no;
  zone "nodes.example.com" { type primary; file "/etc/bind/zones/nodes.cu"; }; };
view "cm" { match-clients { cmcc; }; recursion no;
  zone "nodes.example.com" { type primary; file "/etc/bind/zones/nodes.cm"; }; };
view "other" { match-clients { any; }; recursion no;
  zone "nodes.example.com" { type primary; file "/etc/bind/zones/nodes.other"; }; };
```

Limits of B and C: the name server sees the **resolver**, not the customer. A Mobile customer who uses a public resolver may get the wrong entry. Services with EDNS client subnet do better. BIND views match the source address of the query only. So every entry must work for every carrier, only less well.

Check from a line of each carrier, and with the resolver of a customer who complains:

```bash
for r in 223.5.5.5 119.29.29.29; do echo "$r: $(dig +short hk.example.com @$r | tr '\n' ' ')"; done
dig +short hk.example.com
```

Remove an entry: take it out of DNS, wait for **twice** the TTL, watch the users on the entry go down (`conntrack -L -p tcp --dport 21001 2>/dev/null | grep -c ESTABLISHED` with nftables, which `ss` does not show; `ss` with realm or gost), then switch it off. Many apps and routers keep an address until they reconnect. Record rules: [cloudflare.md](../../references/cloudflare.md).

## 6. Forwarding panels

Web panels that manage ports, users and quotas on many relays. An agent runs as **root** on each server and takes orders from the panel. One stolen panel login redirects all traffic.

| Panel | Licence, state 2026-12-16 | Facts | Trust |
|---|---|---|---|
| nyanpass | **closed source**, paid. [Docs](https://nyanpass.pages.dev/) | licence key bound to a domain. The panel stops when the licence ends or the clock is wrong. Docs say: not on a mainland server, HTTPS required, do not forward QUIC without need. Widely used by sellers | `unverified`: you cannot read the code |
| nyanpass "licence-free" builds | binaries from strangers on GitHub | nobody can say what they contain | do not use |
| [bqlpfy/flux-panel](https://github.com/bqlpfy/flux-panel) | Apache-2.0, last push 2026-04-23, releases 1.4.3 and 2.0.7-beta. **Paused** by the author | based on gost. First login `admin_user` / `admin_user`. Agent in `/etc/gost` | `community`, do not start new |
| [Sagit-chu/flvx](https://github.com/Sagit-chu/flvx) | GPL-3.0, 3.0.1-rc17 (2026-12-14) | continues flux-panel. Same default login. Ports 6366 and 6365. Publishes security notes: the October 2026 Go fix needs new agents on **all** nodes | `community`, the active one of this line |
| [poouo/Forwardx](https://github.com/poouo/Forwardx) | AGPL-3.0, v2.3.310 (2026-12-16), first commit April 2026 | nftables, realm, gost, nginx, billing. Port 9810, plain HTTP until you add a proxy | `community`, very fast releases |
| [hajidishu/nekopass](https://github.com/hajidishu/nekopass) | GPL-3.0, v0.20.6 (2026-12-15), first commit October 2026 | imports nyanpass rules. Ports 8080 and 9443, random first password | `unverified`, two months old |
| [wcwq99/realm](https://github.com/wcwq99/realm) | MIT, v3.2.6 (2026-06-13) | script with a small web panel for one server | `community` |

Before you install one:

1. Fewer than ten forwards do not need a panel. A file per server in your own Git is safer.
2. Panel host abroad, its own machine, HTTPS, address list for the login, default password changed **before** the port is open.
3. The agent install command from the panel contains a secret. Do not paste it in a chat.
4. Pin the version on panel and agents. Update one entry first.
5. Know the way back: export the rules, and keep the plain nftables file of section 2 ready on each entry. If the panel dies, the agents may keep the last rules or stop. Test it once on a spare entry.
6. Do not buy "a panel account" as your only path. The seller sees the addresses of your customers.

## 7. Tests, switch and rollback

Test from a line inside the mainland, per carrier, before a customer does.

```bash
E=203.0.113.10; P=21001; SNI=www.example.com
for i in $(seq 20); do
  curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve "$SNI:$P:$E" "https://$SNI:$P/"
done | sort | uniq -c
```

`000` is a failure. For REALITY the SNI is the borrowed name, and 20 of 20 must answer. Then a real client, a 200 MB download through it, and the same again at 21:30. Hysteria2 needs a real client from the start.

On the landing, check that customers arrive through the entry:

```bash
ss -Htn state established '( sport = :21001 )' | awk '{print $4}' | sed 's/:[0-9]*$//' | sort | uniq -c | sort -rn | head
```

Switch, following [the universal procedure](README.md#4-universal-switch-procedure):

1. Build on a spare port. Test.
2. Arm the undo on the entry before you touch the live port:

```bash
nft list table ip cn_relay > /root/cn_relay.before
cat > /root/undo.sh <<'EOF'
#!/bin/bash
{ echo 'table ip cn_relay'; echo 'delete table ip cn_relay'; cat /root/cn_relay.before; } > /run/undo.nft
nft -f /run/undo.nft
EOF
chmod 700 /root/undo.sh
systemd-run --on-active=10min --unit=undo-switch /root/undo.sh
```

3. Change **one** entry. Impact: open connections on it may drop once.
4. Twenty probes, a real client, five minutes of watching. Good: `systemctl stop undo-switch.timer`. Bad: run `/root/undo.sh`.
5. Next entry. Keep the old path for 24 hours, over one evening peak.

## 8. When the entry is shut down

Hosts in the mainland close relays for three reasons: traffic with equal volume in and out to foreign addresses, an unfiled name in `Host` or SNI, and orders from above. It comes without warning and usually without a refund.

Within ten minutes:

1. Remove the entry from DNS or set its line to another entry. Do not wait for the provider's answer.
2. Check that the other entries can carry the evening. One full entry is worse than a slower path.
3. Tell customers to update the subscription only if the address was in it directly. Reply text: [support-playbook-zh.md](../clients/support-playbook-zh.md#11-general-outage).

Then:

4. Rotate what was on the machine: tunnel password, agent secret, SSH keys. Treat the disk as read by others.
5. Remove its address from the guard on the landing.
6. Find out if it was the host (console shows a lock), a block (port dead from abroad or from other provinces), or a dead machine.
7. Do not open the next entry at the same company with the same account and pattern.

Prepare now: a list of entries with owner, end date and port map in your own notes, one Hong Kong entry and one direct UDP node per location that are always in the subscription, and a monthly test with the biggest entry switched off.

## 9. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Port open on the entry, no data | landing blocks the entry, or the part from entry to landing is filtered | tcpdump on the landing | guard list, or section 3 |
| Handshake works, downloads stop after some kB | MTU on the line or tunnel | `ping -M do -s 1372` | MSS clamp of section 2 |
| Works for Telecom, not for Mobile | entry has no Mobile line, wrong DNS line | `dig` with the customer's resolver, mtr from a Mobile line | other entry for that carrier |
| Dies every evening | entry port speed, or seller oversold the line | `iperf3` from entry to landing at 21:00 | second entry, less customers per entry |
| After some hours nothing from this entry to this landing | the pair is blocked | the same landing from another entry works | TLS tunnel, other landing address. Do not cycle ports |
| UDP dead, TCP fine | host blocks UDP, or no UDP rule | tcpdump on both ends | TCP nodes on that entry |
| Device limit hits everyone | all customers share the entry address | panel online list | PROXY protocol on both ends at the same moment, or limit off |
| `conntrack: table full` in the kernel log | many short flows | `sysctl net.netfilter.nf_conntrack_count` | raise the maximum, [dnat.md](dnat.md#9-conntrack-and-mss) |
| Customer reaches the entry, SNI reset | host or carrier filters the unfiled name | another SNI on the same port | name that fits, or an entry outside the mainland |
| Panel agent offline, forwards still run | panel blocked from the mainland | agent log | panel through a proxy. Do not reinstall the agent |

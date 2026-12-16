# Port Forwarding Runbook: nftables, iptables, realm, socat, HAProxy, nginx stream

The relay dials the exit. No tunnel software. Use it when the relay can reach the exit with real data.

| | |
|---|---|
| Sources | [nftables wiki, NAT](https://wiki.nftables.org/wiki-nftables/index.php/Performing_Network_Address_Translation_(NAT)), https://github.com/zhboner/realm (MIT, last push 2026-08-30, v2.9.6), [HAProxy manual](https://docs.haproxy.org/), [nginx stream](https://nginx.org/en/docs/stream/ngx_stream_core_module.html) |
| Trust | nftables, HAProxy, nginx: `verified`, `official`. realm: `verified`, `third-party` |
| Choose it when | bulk TCP from the relay to the exit passes, or a kernel tunnel to the exit is up and only the last step is missing |
| Do not choose it when | the exit address is blacklisted, or the relay's datacenter allows only some foreign ranges |
| Main risk | the exit's public address becomes visible as a destination for heavy traffic. One fresh exit was blocked nationwide about 8 hours after it took 60 to 80 GB/h |

Background and traps: [references/tunnels.md](../../references/tunnels.md) sections 6, 14, 21 and 23.

## 1. Which forwarder

| Method | Layer | CPU | Sees data test | Client address at the exit | Split over exits | UDP |
|---|---|---|---|---|---|---|
| nftables DNAT | kernel | lowest | no process to watch | relay address (masquerade) | `numgen` weights | yes, add rules |
| iptables DNAT | kernel | lowest | same | relay address | `statistic` module | yes |
| realm | userspace | low | process | PROXY protocol option | `roundrobin` weights or `iphash` | yes |
| HAProxy | userspace | medium | health checks | `send-proxy-v2` | yes, removes dead exits by itself | no |
| nginx stream | userspace | medium | passive | `proxy_protocol on` | yes | yes |
| socat | userspace, one process per connection | high | process | no | no | yes |
| gost | userspace | medium | process | see [gost.md](gost.md) | yes | yes |

Default: nftables with [dnat.sh](../../scripts/relay/dnat.sh). Take HAProxy when you need a dead exit to leave the rotation without a person.

## 2. Test the path first

From the relay, read-only for the exit:

```bash
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:198.51.100.20 https://www.example.com:21001/; done | sort | uniq -c
curl -o /dev/null -m 20 -w '%{speed_download}\n' http://198.51.100.20:18888/100MB.bin    # start scripts/node/nettest.sh on the exit first
```

`000` is a failure. A small request that works does not prove bulk data.

## 3. nftables

With the script (TCP, same port on both sides, adds the boot unit, conntrack size and MSS clamp):

```bash
ssh RELAY 'MAP="21001:198.51.100.20 21002:10.90.0.2" DRYRUN=1 bash -s' < scripts/relay/dnat.sh    # shows the diff
ssh RELAY 'MAP="21001:198.51.100.20 21002:10.90.0.2" bash -s' < scripts/relay/dnat.sh             # apply
```

By hand, `/etc/nftables-relay-dnat.nft`:

```nft
table ip relay_dnat {
  chain pre {
    type nat hook prerouting priority -110; policy accept;
    tcp dport 21001 counter dnat to 198.51.100.20:21001
    udp dport 25001 counter dnat to 198.51.100.20:51820
  }
  chain post {
    type nat hook postrouting priority 90; policy accept;
    ip daddr 198.51.100.20 tcp dport 21001 counter masquerade
    ip daddr 198.51.100.20 udp dport 51820 counter masquerade
  }
  chain mssclamp {
    type filter hook forward priority -150; policy accept;
    tcp flags syn tcp option maxseg size set rt mtu
  }
}
```

Load or replace in one transaction, so there is no moment without rules:

```bash
nft list table ip relay_dnat > /root/relay_dnat.before 2>/dev/null
{ echo "table ip relay_dnat"; echo "delete table ip relay_dnat"; cat /etc/nftables-relay-dnat.nft; } > /run/rd.nft
nft -c -f /run/rd.nft && nft -f /run/rd.nft
```

The first line creates an empty table, so the delete also works on a first load. Impact: open connections keep their mapping, new ones follow the
new map. Rollback: the same three lines with `/root/relay_dnat.before`.

Boot unit, `/etc/systemd/system/relay-dnat.service`:

```ini
[Unit]
Description=Relay DNAT
After=network-online.target nftables.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStartPre=-/usr/sbin/nft delete table ip relay_dnat
ExecStart=/usr/sbin/nft -f /etc/nftables-relay-dnat.nft
ExecStop=-/usr/sbin/nft delete table ip relay_dnat

[Install]
WantedBy=multi-user.target
```

Sysctl, `/etc/sysctl.d/99-relay-dnat.conf`, then `sysctl --system`:

```ini
net.ipv4.ip_forward = 1
net.netfilter.nf_conntrack_max = 1048576
net.netfilter.nf_conntrack_tcp_timeout_established = 10800
```

### Split one port over several exits

```nft
tcp dport 21001 counter dnat to numgen inc mod 10 map {
    0 : 198.51.100.20, 1 : 198.51.100.20, 2 : 198.51.100.20, 3 : 198.51.100.20, 4 : 198.51.100.20,
    5 : 10.90.0.2, 6 : 10.90.0.2, 7 : 10.90.0.2, 8 : 10.90.0.6, 9 : 10.90.0.6 } : 21001
```

Every target needs its own masquerade line. Interval keys (`0-4 : ...`) load on most versions and crashed one, so check with `nft -c` and keep explicit
slots if it complains. A dead leg fails exactly its weight of the connections: 20% of weight, 20% failures. Mixed legs (routed and local listener)
need the `vmap` form in [section 23](../../references/tunnels.md#23-weighted-splits-in-nftables-forms-that-load-and-what-a-dead-leg-costs).
To keep one user on one exit, hash the source: `dnat to jhash ip saddr mod 2 map { 0 : 198.51.100.20, 1 : 10.90.0.2 }`.

## 4. iptables

Only when the host already runs everything in iptables. Do not mix with the nft table for the same port.

```bash
iptables -t nat -A PREROUTING -p tcp --dport 21001 -m comment --comment relay-dnat -j DNAT --to-destination 198.51.100.20:21001
iptables -t nat -A POSTROUTING -d 198.51.100.20 -p tcp --dport 21001 -m comment --comment relay-dnat -j MASQUERADE
iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -m comment --comment relay-dnat -j TCPMSS --clamp-mss-to-pmtu
iptables -I FORWARD -d 198.51.100.20 -j ACCEPT; iptables -I FORWARD -s 198.51.100.20 -j ACCEPT   # only with a FORWARD policy of DROP
# 50/50 split: place this line before the plain rule
iptables -t nat -I PREROUTING 1 -p tcp --dport 21001 -m statistic --mode nth --every 2 --packet 0 -j DNAT --to-destination 10.90.0.2:21001
netfilter-persistent save
```

Rollback: repeat each line with `-D` in place of `-A` or `-I N`. Never `iptables -F` on a remote host.

## 5. realm

```bash
cd "$(mktemp -d)"; V=v2.9.6
curl -fsSLO https://github.com/zhboner/realm/releases/download/$V/realm-x86_64-unknown-linux-musl.tar.gz
sha256sum realm-*.tar.gz            # compare with the digest on the release page
tar xzf realm-*.tar.gz && install -m 755 realm /usr/local/bin/realm
```

`/etc/realm/relay.toml`:

```toml
[log]
level = "warn"
output = "stdout"

[network]
no_tcp = false
use_udp = true
tcp_timeout = 5
udp_timeout = 30
tcp_keepalive = 15

[[endpoints]]
listen = "0.0.0.0:21001"
remote = "198.51.100.20:21001"
extra_remotes = ["10.90.0.2:21001"]
balance = "roundrobin: 4, 1"
```

```ini
[Unit]
Description=realm relay
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/realm -c /etc/realm/relay.toml
Restart=always
RestartSec=3
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

The log default is `off`: set a level or you are blind. `roundrobin` has no health check. To pass the client address set `send_proxy = true` and
`send_proxy_version = 2`, only when the inbound on the exit expects it. One-off test: `realm -l 0.0.0.0:21001 -r 198.51.100.20:21001`.

## 6. HAProxy, with automatic removal of a dead exit

`/etc/haproxy/haproxy.cfg`:

```text
global
    maxconn 60000
    log /dev/log local0 notice
defaults
    mode tcp
    log global
    timeout connect 5s
    timeout client  3h
    timeout server  3h
listen de
    bind :21001
    balance leastconn
    option tcp-check
    server exit_a 198.51.100.20:21001 check inter 10s fall 3 rise 2 weight 40
    server exit_b 10.90.0.2:21001     check inter 10s fall 3 rise 2 weight 10
    server spare  10.90.0.6:21001     check backup
```

`haproxy -c -f /etc/haproxy/haproxy.cfg && systemctl reload haproxy`. Reload keeps open connections in the old process. A TCP check only proves that
the port opens; a path that connects and carries no data still looks healthy. Add `send-proxy-v2` to a server line to pass the client address.
Xray then needs `"sockopt": {"acceptProxyProtocol": true}` on that inbound, and every other sender to it breaks.

## 7. nginx stream

```nginx
stream {
    upstream de { least_conn; server 198.51.100.20:21001 max_fails=3 fail_timeout=20s; server 10.90.0.2:21001 backup; }
    server { listen 21001; proxy_connect_timeout 5s; proxy_timeout 3h; proxy_pass de; }
    server { listen 25001 udp; proxy_timeout 60s; proxy_pass 198.51.100.20:51820; }
}
```

Debian and Ubuntu need `libnginx-mod-stream`. `nginx -t && systemctl reload nginx`. Several TLS services on 443 by name:
[section 18](../../references/tunnels.md#18-sharing-port-443-between-services-sni-router).

## 8. socat

Good for one quick test, not for users: it forks a process per connection.

```bash
socat TCP4-LISTEN:21099,fork,reuseaddr TCP4:198.51.100.20:21001
socat UDP4-LISTEN:25001,fork,reuseaddr UDP4:198.51.100.20:51820
```

## 9. Conntrack and MSS

| Check | Command | Act when |
|---|---|---|
| Table fill | `cat /proc/sys/net/netfilter/nf_conntrack_{count,max}` | above 70%: raise the limit, then look for dead flows |
| Full table | `dmesg -T \| grep 'table full'` | new users fail while old ones work |
| Memory | about 300 bytes per entry on 64-bit | keep `max` near 64k per GB of RAM, as dnat.sh does |
| Established timeout | default 5 days filled a 262k table in about 2 days | 10800 |
| Source ports | one relay to one exit port has at most about 64k flows | `ss -s` near 60k: add a second target address |
| MSS | `nft list chain ip relay_dnat mssclamp` | pages hang on tunnels: clamp missing |

Moving to a new map does not move open flows. Do not flush conntrack: it drops every user on the relay.

## 10. Verify

From a third in-country server, never from the relay itself. A local request skips PREROUTING and tests the local listener.

```bash
RELAYS="relay-a:203.0.113.10" LOCS="de:21001" TRIES=20 bash -s < scripts/relay/data_matrix.sh     # run on the third server
ssh RELAY 'nft list table ip relay_dnat'                                                          # counters rise on both chains
```

With a split, use at least 40 tries. Check that the exit country is right: an exit can also listen on other locations' ports.

## 11. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Counter in `pre` rises, nothing in `post` | `ip_forward=0` or FORWARD policy drop | `sysctl net.ipv4.ip_forward`; `iptables -S FORWARD` | enable, or accept the exit |
| Both counters rise, no answer | exit unreachable, or blocks the relay | `tcpdump -ni any host 198.51.100.20` shows SYN only | test direct; exit firewall; blacklist check |
| Works from abroad, not from Iran, on every relay | exit address blacklisted | three vantage points in [iran-filtering.md](../../references/iran-filtering.md#3-diagnostic-procedure-three-vantage-points) | reverse tunnel |
| A fixed share of requests fails | one leg of the split is dead | per-leg test port | take the leg out |
| Port serves an old service | older table or listener | `nft list tables`; `iptables -t nat -S` | delete the stale rule |
| Per-IP limit hits everyone | exit sees one relay address | panel IP limit log | remove the IP limit, or use PROXY protocol |
| Rules gone after reboot | unit not enabled, or another tool flushed | `systemctl is-enabled relay-dnat` | enable; order it after the other tool |
| New table refuses to load | chain named with a reserved word such as `fwd`, or rules on one line | `nft -c -f` | rename, one rule per line |

## 12. Rollback

`systemctl disable --now relay-dnat` removes the table. Users of these ports lose the path at once, so start the old path first. For userspace
forwarders stop the unit and start the previous one. Keep DNS on the other relay of the location while you work.

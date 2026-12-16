# UDP Helpers Runbook: udp2raw, phantun, UDPspeeder, kcptun

Small tools that change how UDP looks or repair its loss. They sit between two ends of a UDP tunnel, usually [WireGuard](wireguard.md).

| Tool | Does | Source, licence | Checked 2026-12-16 | Status |
|---|---|---|---|---|
| udp2raw | wraps UDP in fake TCP, ICMP or UDP headers, encrypts, blocks replay | https://github.com/wangyu-/udp2raw, MIT | 20261129.0, last push 2026-12-01 | `verified`, `third-party` |
| phantun | rewrites UDP to TCP-looking segments through a TUN device, no encryption, multi-core | https://github.com/dndx/phantun, MIT or Apache-2.0 | v0.8.1 (2025-08-23), last push 2026-08-22 | `verified`, `third-party` |
| UDPspeeder | forward error correction: sends spare packets to hide loss | https://github.com/wangyu-/UDPspeeder, MIT | 20261202.0 | `verified`, `third-party` |
| kcptun | TCP over KCP | `xtaci/kcptun` | the repository answers 404 on GitHub | `deprecated`: no upstream. Do not install a copy from a fork |

Use instead of kcptun: the `kcp` transports of [backpack.md](backpack.md) or [frp.md](frp.md), [hysteria2-tunnel.md](hysteria2-tunnel.md), or UDPspeeder under WireGuard. The KCP library
itself (`xtaci/kcp-go`) is still published.

## 1. Choose

| Fact from your test | Tool |
|---|---|
| UDP dies after 3 packets, TCP passes | phantun first (less overhead), udp2raw `faketcp` second |
| UDP and TCP die, ping passes | udp2raw `--raw-mode icmp`, or [dns-icmp.md](dns-icmp.md) |
| UDP passes with 3 to 20% loss | UDPspeeder |
| TCP through an HTTP proxy or a CDN only | none of these: they are not real TCP. Use [wstunnel.md](wstunnel.md) |

Fake TCP has no retransmission and no congestion control, so there is no TCP-over-TCP slowdown. A filter that rebuilds real TCP sessions sees through it.

| | udp2raw | phantun |
|---|---|---|
| Overhead on top of UDP | 44 bytes | 12 bytes |
| WireGuard MTU on a 1500 path | about 1300 | 1428 (IPv4), 1408 (IPv6) |
| Encryption | yes, AES-128 by default | none, WireGuard has its own |
| CPU | one thread | all cores |
| Setup | adds one iptables rule itself | NAT rules and forwarding by you |

## 2. udp2raw for both ends

```bash
cd "$(mktemp -d)"; V=20261129.0
curl -fsSLO https://github.com/wangyu-/udp2raw/releases/download/$V/udp2raw_amd64.tar.gz     # compare its digest with the release page
tar xzf udp2raw_amd64.tar.gz; ls; install -m 755 udp2raw_amd64 /usr/local/bin/udp2raw
mkdir -p /etc/udp2raw; chmod 700 /etc/udp2raw
```

One option per line, no quotes, so the key stays out of `ps`. Exit, `/etc/udp2raw/server.conf`, mode 600:

```text
-s
-l 0.0.0.0:4096
-r 127.0.0.1:51820
-k REPLACE_WITH_LONG_PASSWORD
--raw-mode faketcp
--cipher-mode aes128cbc
--auth-mode hmac_sha1
--keep-rule
--wait-lock
--retry-on-error
```

Relay, `/etc/udp2raw/de.conf`, mode 600:

```text
-c
-l 127.0.0.1:3333
-r 198.51.100.20:4096
-k REPLACE_WITH_LONG_PASSWORD
--raw-mode faketcp
--cipher-mode aes128cbc
--auth-mode hmac_sha1
--keep-rule
--wait-lock
--retry-on-error
```

```ini
[Unit]
Description=udp2raw %i
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/udp2raw --conf-file /etc/udp2raw/%i.conf
Restart=always
RestartSec=3
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
```

Save it as `udp2raw@.service`, start `udp2raw@server` on the exit, then `udp2raw@de` on the relay. WireGuard on the relay: `Endpoint = 127.0.0.1:3333`, `MTU = 1300` on **both** ends.

The default auth mode is md5: set `hmac_sha1`. `--keep-rule` re-adds the rule that stops kernel RST packets when another tool flushes the firewall. `udp2raw --clear` removes its rules.

## 3. phantun for both ends

```bash
cd "$(mktemp -d)"; V=v0.8.1
curl -fsSLO https://github.com/dndx/phantun/releases/download/$V/phantun_x86_64-unknown-linux-musl.zip
unzip phantun_*.zip; ls; install -m 755 phantun_server phantun_client /usr/local/bin/ 2>/dev/null || ls     # binary names as listed by ls
sysctl -w net.ipv4.ip_forward=1; echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/99-phantun.conf
```

| | Exit (server) | Relay (client) |
|---|---|---|
| Command | `RUST_LOG=info phantun_server --local 4567 --remote 127.0.0.1:51820` | `RUST_LOG=info phantun_client --local 127.0.0.1:3333 --remote 198.51.100.20:4567` |
| Its TUN address | 192.168.201.2 | 192.168.200.2 |
| NAT it needs | DNAT TCP 4567 to 192.168.201.2 | masquerade for 192.168.200.2 |

Exit:

```nft
table ip phantun {
  chain prerouting {
    type nat hook prerouting priority dstnat; policy accept;
    iif "eth0" tcp dport 4567 dnat to 192.168.201.2
  }
}
```

Relay:

```nft
table ip phantun {
  chain postrouting {
    type nat hook postrouting priority srcnat; policy accept;
    ip saddr 192.168.200.0/24 oif "eth0" masquerade
  }
}
```

Run each command in a unit as in section 2. A FORWARD policy of `drop` needs an accept for the TUN interface. Both ends need the same minor version.

## 4. UDPspeeder

Exit, then relay. `-f20:10` sends 10 spare packets for each 20, so 50% more traffic:

```bash
speederv2 -s -l0.0.0.0:4097 -r127.0.0.1:51820 -f20:10 -k REPLACE --timeout 8
speederv2 -c -l127.0.0.1:3334 -r198.51.100.20:4097 -f20:10 -k REPLACE --timeout 8
```

Measure loss first: `-f20:4` is enough for about 5%. The key only scrambles with XOR: it is not encryption. To hide loss **and** the UDP shape, point UDPspeeder at the local udp2raw port.
Loss that comes from a full port gets worse with more packets.

## 5. Verify and troubleshoot

```bash
wg show wgde latest-handshakes; ping -c 100 -i 0.1 10.80.0.2; iperf3 -c 10.80.0.2 -t 60
```

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| udp2raw logs `handshake` again and again | key, mode or cipher differ, or RST from the kernel | both logs; `iptables -S \| grep -i udp2raw` | same options; `--keep-rule` |
| Small pings pass, transfers hang | MTU | log line about packets above 1375 | WireGuard MTU 1300, also on the far end |
| Breaks after a firewall reload | the rule was flushed | same | `--keep-rule` |
| phantun: no answer to SYN | DNAT, forwarding or provider firewall | `tcpdump -ni any tcp port 4567` | section 3 |
| Works for minutes, then dies | filter notices the missing TCP behaviour | restart helps for a while | real TCP or TLS carrier |
| 100% of one core, low speed | udp2raw is single threaded | `top -H` | phantun |

## 6. Rollback

Stop both units, run `udp2raw --clear` or `nft delete table ip phantun`, set the WireGuard `Endpoint` and MTU back, and restart wg-quick. Impact: this link's users drop for some seconds.

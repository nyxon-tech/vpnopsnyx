# Paqet Runbook

Raw TCP packets made by hand, with encrypted KCP inside. The relay dials the exit. No kernel TCP connection exists, so filters that kill UDP or that
track TCP state may let it pass.

| | |
|---|---|
| Core | https://github.com/hanselime/paqet |
| Trust | `verified`, `third-party`, `community`, `high-impact`. Licence MIT. Upstream warns that it is in active development |
| Upstream activity | last push 2026-12-14, v1.0.0-alpha.21 (2026-08-22), checked 2026-12-16. **alpha.21 changed the wire protocol**: both ends must run the same version |
| Managers | https://github.com/behzadea12/Paqet-Tunnel-Manager (no licence file, last push 2026-10-24) and https://github.com/g3ntrix/paqet-tunnel (MIT, last push 2026-09-08, built for alpha.20). Both are `community`, run as root, and change sysctl, iptables, limits and systemd. Inspect first |
| Choose it when | TCP connects but stalls, UDP dies after 3 packets, and raw TCP segments pass |
| Do not choose it when | you need a stable format or a small CPU. KCP in userspace costs much more than a kernel link |

## 1. Facts

| Item | Value |
|---|---|
| Binary | `/usr/local/bin/paqet` (your choice), runs as root for raw sockets |
| Config | `/etc/paqet/NAME.yaml`, mode 600 |
| Port | one high port on the exit, for example 9999. Never 80 or 443: the needed iptables rules would hit the exit's own outgoing web traffic |
| Commands | `run`, `secret`, `ping`, `dump`, `version` |
| Firewall | pcap sees packets **before** netfilter: `ufw deny` does not close the port. Only the key protects it |

## 2. Install on both hosts

```bash
cd "$(mktemp -d)"; V=v1.0.0-alpha.21; A=amd64
curl -fsSLO https://github.com/hanselime/paqet/releases/download/$V/paqet-linux-$A-$V.tar.gz
curl -fsS https://api.github.com/repos/hanselime/paqet/releases/tags/$V | grep -A40 "paqet-linux-$A-" | grep -m1 digest
sha256sum paqet-*.tar.gz                              # must equal the digest above
tar xzf paqet-*.tar.gz; ls -l                          # the binary name carries os and arch
install -m 755 paqet_linux_$A /usr/local/bin/paqet  
mkdir -p /etc/paqet && chmod 700 /etc/paqet
```

Network facts that the config needs, on each host:

```bash
IF=$(ip r get 1.1.1.1 | sed -n 's/.* dev \([^ ]*\).*/\1/p'); GW=$(ip r | awk '/^default/{print $3; exit}')
ip -4 -br a show $IF; ping -c1 $GW >/dev/null; ip neigh show $GW dev $IF      # lladdr = router_mac
```

## 3. Config for both ends

Make the key once with `paqet secret` and move it through a pipe.

Exit, `/etc/paqet/server.yaml`:

```yaml
role: "server"
log: { level: "info" }
listen:
  addr: ":9999"
network:
  interface: "eth0"
  ipv4:
    addr: "198.51.100.20:9999"       # same port as listen.addr
    router_mac: "aa:bb:cc:dd:ee:ff"
transport:
  protocol: "kcp"
  conn: 1
  kcp:
    mode: "fast"
    block: "aes"
    key: "REPLACE_WITH_SECRET"
```

Relay, `/etc/paqet/de.yaml`:

```yaml
role: "client"
log: { level: "info" }
forward:
  - listen: "0.0.0.0:21001"
    target: "127.0.0.1:21001"        # seen from the exit
    protocol: "tcp"
network:
  interface: "eth0"
  ipv4:
    addr: "203.0.113.10:0"           # port 0: random source port
    router_mac: "aa:bb:cc:dd:ee:ff"
server:
  addr: "198.51.100.20:9999"
transport:
  protocol: "kcp"
  conn: 1                            # 2 to 8 spreads load over more flows
  kcp:
    mode: "fast"
    block: "aes"
    key: "REPLACE_WITH_SECRET"
```

`block: none` and `block: null` switch authentication off: anyone who finds the port can use the exit. Do not use them.

Rules on the exit. Without them the kernel answers with RST and kills the session:

```bash
P=9999
iptables -t raw    -A PREROUTING -p tcp --dport $P -j NOTRACK
iptables -t raw    -A OUTPUT     -p tcp --sport $P -j NOTRACK
iptables -t mangle -A OUTPUT     -p tcp --sport $P --tcp-flags RST RST -j DROP
```

Unit on both ends, `/etc/systemd/system/paqet-NAME.service`. Put the three rules in `ExecStartPre=-` lines on the exit so they survive a reboot:

```ini
[Unit]
Description=paqet NAME
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/paqet run -c /etc/paqet/NAME.yaml
Restart=always
RestartSec=5
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
```

## 4. Verify

Run it in the foreground first, then enable the unit.

```bash
paqet dump -p 9999                         # exit: do packets arrive?
paqet ping -c /etc/paqet/de.yaml           # relay: one test packet
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

Run the loop from a third in-country server. Watch CPU on both ends under load, and check again after a reboot and after 24 hours.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Times out at once | key, version, MAC or interface wrong | `paqet version` on both ends; `ip neigh` | correct; same release on both |
| `dump` shows packets, no session | RST rule missing | `iptables -t mangle -S OUTPUT` | add the rules |
| `dump` shows nothing | raw TCP without a handshake is dropped on the path, or by the provider's firewall | `tcpdump` on both ends | other carrier |
| Dies after the provider moved the VM | gateway MAC changed | `ip neigh` | update `router_mac` |
| One core at 100% | KCP load | `top -H` | lower `mode`, or split users over two relays |
| Upgrade on one end, dead tunnel | wire format change | `paqet version` | same version on both |

## 6. Rollback

```bash
systemctl disable --now paqet-NAME
iptables -t raw -D PREROUTING -p tcp --dport 9999 -j NOTRACK; iptables -t raw -D OUTPUT -p tcp --sport 9999 -j NOTRACK
iptables -t mangle -D OUTPUT -p tcp --sport 9999 --tcp-flags RST RST -j DROP
```

Remove only rules and routes recorded during the change. If a manager script was used, restore sysctl, limits and earlier services from your
snapshot. Then confirm normal routing and the old path. The same engine is also available as the `pck` carrier of [backpack.md](backpack.md).

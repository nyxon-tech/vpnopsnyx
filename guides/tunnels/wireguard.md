# WireGuard Link Runbook (relay to exit)

An encrypted kernel link between your own two servers. This file is about the carrier link. WireGuard as a service for end users is in
[references/tunnels.md section 10](../../references/tunnels.md#10-wireguard-through-relays).

| | |
|---|---|
| Source | https://www.wireguard.com/, https://github.com/WireGuard/wireguard-tools, `wg(8)`, `wg-quick(8)` |
| Trust | `verified`, `official` |
| Variant | AmneziaWG, https://github.com/amnezia-vpn/amneziawg-go (MIT, last push 2026-12-09), changes the packet shape. Same UDP limits |
| Choose it when | UDP flows between the two hosts survive more than a few packets, and you want encryption on the link |
| Do not choose it when | the 50-packet test of section 1 stops after 3. Plain WireGuard is easy to recognise and is filtered on many cross-border paths |

## 1. Test UDP first

```bash
# exit: receiver that stops by itself after 5 minutes
ssh EXIT 'cat > /run/udp_survival.py; systemd-run --unit=udpecho -p RuntimeMaxSec=300 /usr/bin/python3 /run/udp_survival.py --serve 51999' < scripts/relay/udp_survival.py
# relay: sender
ssh RELAY 'python3 - --probe 198.51.100.20 51999' < scripts/relay/udp_survival.py
```

`[50, 50, ...]` means flows survive. `[3, 0, 0, ...]` is the per-flow allowance: stop here, or put WireGuard inside a TCP carrier (section 5).
Test the other direction too, because the dialing side matters.

## 2. Keys

```bash
umask 077; mkdir -p /etc/wireguard; cd /etc/wireguard
wg genkey > wgde.key; wg pubkey < wgde.key > wgde.pub; cat wgde.pub      # only the public key leaves the host
wg genpsk > wgde.psk                                                     # on one host, copy through scp
```

Never print, paste or commit a private key. Rotate any key that was exposed during diagnosis.

## 3. Config for both ends

Relay dials the exit. Relay, `/etc/wireguard/wgde.conf`, mode 600:

```ini
[Interface]
Address = 10.80.0.1/30
MTU = 1420
Table = off
PostUp = wg set %i private-key /etc/wireguard/wgde.key

[Peer]
PublicKey = EXIT_PUBLIC_KEY
PresharedKey = REPLACE_WITH_PSK
Endpoint = 198.51.100.20:51820
AllowedIPs = 10.80.0.2/32
PersistentKeepalive = 25
```

Exit, `/etc/wireguard/wgrel.conf`, mode 600:

```ini
[Interface]
Address = 10.80.0.2/30
ListenPort = 51820
MTU = 1420
Table = off
PostUp = wg set %i private-key /etc/wireguard/wgrel.key

[Peer]
PublicKey = RELAY_PUBLIC_KEY
PresharedKey = REPLACE_WITH_PSK
AllowedIPs = 10.80.0.1/32
```

`Table = off` stops wg-quick from adding routes, so a wrong `AllowedIPs` cannot steal the management route. The `/30` address still gives the
connected route that this link needs. For a reverse link, the exit dials: move `Endpoint` and `PersistentKeepalive` to the exit and `ListenPort` to the relay.

```bash
systemctl enable --now wg-quick@wgrel     # exit first (the listener)
systemctl enable --now wg-quick@wgde      # relay
iptables -I INPUT 1 -p udp --dport 51820 ! -s 203.0.113.10 -j DROP    # exit: only the relay may talk to the port
```

Bring up one peer at a time. Several exits: one interface per exit, so one mistake touches one link.

## 4. Send user traffic through it

```bash
ssh RELAY 'MAP="21001:10.80.0.2" DRYRUN=1 bash -s' < scripts/relay/dnat.sh     # review, then run without DRYRUN
```

See [dnat.md](dnat.md) for masquerade, MSS clamp and splits.

## 5. When UDP does not survive

| Carrier | How | WireGuard MTU |
|---|---|---|
| Backhaul, reverse | server `transport = "tcp"`, `accept_udp = true`, `ports = ["25001=127.0.0.1:51820"]`, see [backhaul.md](backhaul.md) | 1280 |
| rathole or frp UDP service | `type = "udp"`, see [rathole.md](rathole.md), [frp.md](frp.md) | 1280 |
| phantun or udp2raw | fake TCP, no retransmits, see [udp2raw-kcptun.md](udp2raw-kcptun.md) | 1428 with phantun (IPv4), about 1300 with udp2raw |
| wstunnel | WebSocket, see [wstunnel.md](wstunnel.md) | 1280 |

Point `Endpoint` at the local carrier port, for example `127.0.0.1:25001`. Real TCP carriers add head-of-line delay: use them when nothing else passes.

## 6. Verify

```bash
wg show wgde latest-handshakes; wg show wgde transfer     # handshake younger than 180 s, both counters grow
ip route get 10.80.0.2; ping -c 50 -i 0.2 10.80.0.2
ping -M do -s 1392 -c 3 10.80.0.2                         # 1392 + 28 = 1420
```

A handshake alone is not proof: return routing or MTU can still be broken. Then make 20 real requests through the relay's public port from a third
in-country server, and repeat after 24 hours.

## 7. Daily commands

| Task | Command | Impact |
|---|---|---|
| Show | `wg show` (prints public keys and endpoints, hides private keys) | none |
| Apply a peer change | `wg syncconf wgde <(wg-quick strip wgde)` | no drop for other peers. Re-run the `PostUp` key command if the private key is not in the file |
| Restart | `systemctl restart wg-quick@wgde` | this link's users drop for a moment |
| Kernel debug | `echo 'module wireguard +p' > /sys/kernel/debug/dynamic_debug/control; dmesg -wT \| grep wireguard` | log volume; turn off with `-p` |

## 8. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| No handshake, TX grows, RX is 0 | UDP filtered, wrong key or wrong port | `tcpdump -ni any udp port 51820` on the exit | packets arrive: keys. None: section 5 |
| Handshake once, then nothing | per-flow allowance | 50-packet test | TCP carrier |
| Handshake fine, sites hang | MTU | `ping -M do` | 1280, then raise |
| SSH lost after `up` | `AllowedIPs = 0.0.0.0/0` without `Table = off` | console: `ip rule`, `ip r` | `wg-quick down`, add `Table = off` |
| Works, stops after idle time | NAT or filter state expired | `latest handshake` old | `PersistentKeepalive = 25` |
| `Required key not available` | destination not in `AllowedIPs` | `wg show wgde allowed-ips` | add the /32 |

## 9. Rollback

```bash
systemctl disable --now wg-quick@wgde      # relay; then the exit's unit
```

Restore the previous config, routes and firewall snapshot. Start the old interface, and check both the management path and the data path.

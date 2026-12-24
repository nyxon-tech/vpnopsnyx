# Tunnels: backhaul, DNAT relays, FOU, SSH reverse, WireGuard over TCP

## Contents
1. Backhaul reverse tunnels (server on the relay, client on the node)
2. Recommended settings and why
3. Backhaul traps
4. Moving a tunnel client to another server (same token)
5. Coordinated restart of a relay tunnel
6. DNAT relay mode (nftables)
7. Temporary nft bridge during migrations
8. FOU / IPIP kernel tunnels
9. SSH reverse tunnels
10. WireGuard through relays
11. Test vantage point and evidence limits
12. BackPack direct L3 and xDi
13. GRE, SIT, and IPIP provider testing
14. DNAT to an L3 tunnel peer
15. Reverse xDi (exit dials relay) and link survival
16. Persistent GRE relay links
17. When a relay gets a new IP
18. Sharing port 443 between services (SNI router)
19. Spotting a throttled relay-exit pair, and a stealth BackPack cutover
20. A tunnel server that wedges after a network blip
21. Failover paths
22. GRE links that die one pair at a time
23. Weighted splits in nftables: forms that load, and what a dead leg costs
24. An exit that must reach an address inside the country
25. A path where only TCP is throttled: Hysteria2 port forward with relay fallback

## 1. Backhaul reverse tunnels

[Backhaul](https://github.com/Musixal/Backhaul) runs a **server** on the relay and a **client** on the
exit node. The client dials the relay's `bind_addr` and keeps a pool of connections open. The server
listens on the forwarded user ports (`ports = ["21001=127.0.0.1:21001"]`) and carries each user
connection through the pool to `127.0.0.1:21001` on the client side, where Xray listens.

Relay (server), `/etc/backhaul/de.toml`:
```toml
[server]
bind_addr = "0.0.0.0:7101"
transport = "wsmux"          # tcp | tcpmux | ws | wsmux | udp
token = "…"                  # the tunnel's identity; never print it
keepalive_period = 75
nodelay = true
heartbeat = 40
channel_size = 2048
mux_con = 8
mux_version = 1
mux_framesize = 32768
mux_recievebuffer = 1048576  # 1 MiB (see traps)
mux_streambuffer = 65536
sniffer = false
web_port = 0
log_level = "info"
ports = ["21001=127.0.0.1:21001"]
```
Node (client), `/etc/backhaul/relay-a.toml`:
```toml
[client]
remote_addr = "RELAY_A_IP:7101"
transport = "wsmux"
token = "…"
connection_pool = 8
aggressive_pool = false
keepalive_period = 75
nodelay = true
dial_timeout = 10
retry_interval = 3
mux_version = 1
mux_framesize = 32768
mux_recievebuffer = 1048576
mux_streambuffer = 65536
sniffer = false
web_port = 0
log_level = "info"
```
Each tunnel is a systemd unit (`ExecStart=/usr/local/bin/backhaul -c /etc/backhaul/<name>.toml`,
`Restart=always`, `LimitNOFILE=1048576`). Config files hold the token, so keep them `chmod 600`.
Menu-driven manager scripts often keep their own registry (for example `/etc/<manager>/tunnels.conf`).
If one is present, update it together with the unit and the toml, or the manager's menu drifts out of sync.

A tunnel is **healthy** when all three hold: the client has established connections to `remote_addr`,
the relay listens on the forward port, and a data test through the relay passes. `systemctl is-active`
stays green on a dead tunnel; the unit only writes errors to its journal.

## 2. Recommended settings and why

| Setting | Value | Reason |
|---|---|---|
| `mux_recievebuffer` | 1 MiB, not the 4 MiB default | With 4 MiB, clients on busy nodes grew to ~1–2 GB RSS and got OOM-killed. At 1 MiB, RSS dropped to under 300 MB with no measurable speed loss |
| `connection_pool` | 8 | Enough to spread the per-flow throttle on foreign-initiated flows; more only adds idle sockets |
| `keepalive_period` / `heartbeat` | 75 / 40 | Keeps NAT state alive without much chatter |
| `nodelay` | true | Interactive traffic |
| `sniffer`, `web_port` | false / 0 | No extra listeners or overhead |
| transport | `wsmux` for Xray TCP; `tcp` + `accept_udp = true` for WireGuard | mux shares a few TCP connections among many user streams; UDP needs the tcp transport's datagram support |

## 3. Backhaul traps

1. **Clients do not re-establish after the server side restarts.** After a plain `systemctl restart` of
   a relay-side tunnel, the node's client often stays stuck: the forward port never reopens and that
   relay's users for that location drop to zero. A full relay reboot usually recovers. Use the
   coordinated restart in section 5.
2. **Pool bloat.** After a reconnect storm, a relay can hold 5–10× more tunnel connections than users
   (healthy mux is roughly 1 tunnel connection per 3 users). RAM grows on both sides and stays there.
   Restarting the pair (coordinated) reclaims it. Detect it with users vs tunnel connections per tunnel
   and the RSS of the backhaul processes (`scripts/relay/relay_conns.sh`).
   High RSS alone is not bloat: one relay tunnel carrying ~10,000 users used 1.7 GB and was back at 0.9 GB
   two minutes after a coordinated restart, because the memory follows the load. Restart only when the
   tunnel-connections-per-user ratio is far above normal.
3. **Stale clients steal the control channel.** A retired server whose client is stopped but still
   *enabled* comes back after a reboot, reconnects with the same token, and takes the relay's control
   channel away from the new server. When you retire a server, always `stop` **and** `disable`.
4. **Units lie.** See the health definition above.
5. **Token = identity.** Anyone with the token can attach. Move tokens only through pipes, and mask them
   in every output (`sed -E 's/(token *= *)".*"/\1"***"/'`).
6. **Port 80 forwards matter.** If the panel's certificate renews with ACME standalone through a relay
   (the domain resolves to relays), the relay tunnel must forward `80` too. Deleting that forward
   silently breaks the next renewal.

## 4. Moving a tunnel client to another server (same token)

This is how you migrate a location, or put a blacklisted exit back to work, **without touching the relay**:

```bash
# 1) copy the client's config and unit to the NEW server without printing the token; do not start it yet
ssh OLD 'tar -C / -cf - etc/backhaul/relay-a.toml etc/systemd/system/relay-a.service' \
  | ssh NEW 'umask 077; tar -C / -xf - && systemctl daemon-reload && systemctl is-active relay-a'   # expect "inactive"
# 2) cut over in one shot, so the relay never sees two clients with one token
ssh OLD 'systemctl disable --now relay-a'
ssh NEW 'systemctl enable --now relay-a'
# 3) verify: established connections to the relay, forward port on the relay, data test from in-country
```

## 5. Coordinated restart of a relay tunnel

Use this for buffer changes or to clear pool bloat, one tunnel at a time, preferably off-peak:
1. On the relay: back up the toml if the operator wants backups, edit it, restart the unit.
2. **Right away**, restart the matching client on the node.
3. On the relay: check "control channel established" in the journal since the restart, the forward port
   listening, and users coming back.
4. After any batch edit, grep every edited toml for the value you meant to write. One bad substitution
   crash-loops the tunnel.

## 6. DNAT relay mode (nftables)

When a relay's DC stops passing data on flows from abroad, reverse tunnels die, but the relay can still
dial out. Forward each location port straight to the exit:

```nft
table ip relay_dnat {
  chain pre  { type nat hook prerouting priority -110;
    tcp dport 21001 counter dnat to EXIT_DE_IP:21001
    tcp dport 21003 counter dnat to EXIT_FI_IP:21003
    tcp dport 8000  counter dnat to PANEL_IP:8000
  }
  chain post { type nat hook postrouting priority 90;
    ip daddr EXIT_DE_IP tcp dport 21001 masquerade
    ip daddr EXIT_FI_IP tcp dport 21003 masquerade
    ip daddr PANEL_IP   tcp dport 8000  masquerade
  }
  chain mssclamp { type filter hook forward priority -150;
    tcp flags syn tcp option maxseg size set rt mtu
  }
}
```
Plus `net.ipv4.ip_forward=1`, a systemd oneshot unit that reloads the file at boot, and conntrack sizing:
`nf_conntrack_max=1048576` and `nf_conntrack_tcp_timeout_established=10800`. The default 5-day timeout
filled a 262k table in about 2 days with dead mobile flows.

Notes:
- Priority `-110` runs before other NAT, and the relay's own backhaul listeners on the same ports are
  simply bypassed. Leave them in place; they let you test the old tunnel locally,
  because local traffic skips PREROUTING.
- Reloading the table (`nft delete table …; nft -f file`) keeps existing flows, since conntrack keeps
  their mapping. Only new connections follow the new map.
- Point a port only at a server that terminates **that** location. An exit's Xray may also listen on
  other locations' port numbers (shared core config), and users would silently exit in the wrong country.
- Nodes now see the relay's IP as the client source, so per-IP limits count the whole relay as one client.
- UDP (WireGuard) is not forwarded by this table.
- DNAT exposes the exit IP to destination blacklisting (see `iran-filtering.md`).
- Name nft chains anything except reserved words such as `fwd`.
- `counter` on every rule lets you see which ports carry traffic (`nft list table ip relay_dnat`).

## 7. Temporary nft bridge during migrations

On the **old** exit, a table named `*_bridge` that DNATs the direct ports to the new exit (prerouting
`dnat to NEW_IP`, postrouting `masquerade`) makes the DIRECT DNS change timing irrelevant. Remove it once
DNS has moved and traffic on the old IP is gone. `FORWARD` policy is usually `accept` on these hosts. If
`iptables -S` complains about incompatible rules, use `nft`.

## 8. FOU / IPIP kernel tunnels

`ip fou add port P ipproto 4` plus `ip link add NAME type ipip remote R local L encap fou encap-sport P
encap-dport P` gives an IP-in-UDP link with no extra software (28 bytes of overhead per packet, no
encryption; the payload is already TLS). Using the same source and destination port makes the flow one
symmetric 5-tuple. It is useful **only** where UDP flows survive; under the per-flow UDP allowance, only
the first 3 pings pass.

## 9. SSH reverse tunnels

`ssh -N -R` (autossh, or wrappers such as FluxTunnel) is fine for **management** paths, for example
letting a sales bot abroad reach a panel inside the country. It is not suited to user traffic: it is a
single TCP flow, it suffers head-of-line blocking, and SSH in and out of filtered DCs often stalls after
the banner.

## 10. WireGuard through relays

- PasarGuard allows one core per node, so WireGuard needs a **second node instance** on the same server,
  attached to a `wg` core (`interface_name`, `private_key`, `listen_port` 51820/udp, `address`).
- Relay: a backhaul server with `transport = "tcp"`, `accept_udp = true`, and
  `ports = ["25001=127.0.0.1:51820"]`. Node: a matching tcp client. The node container builds its own NAT
  (`wg0` → eth0).
- The panel's `/sub/<token>/wireguard` returns a zip of `.conf` files for the official app. Add DNS,
  keepalive and MTU (1280 is safe) through host overrides.
- Test with a real handshake from inside a throwaway network namespace, run from an
  in-country server.
- Check usage before investing: in one fleet WireGuard carried **zero bytes** across all nodes for days,
  while it would have needed UDP forwarding added on every DNAT relay.

## 11. Test vantage Point And Evidence Limits

Before trusting a client delay test or panel request from an operator workstation,
confirm whether a VPN, TUN interface, or system proxy is active and identify the
egress country. A foreign egress can make an in-country-only relay look unavailable.
Use an independent in-country probe for customer-path decisions.
An optional lookup such as `curl -s https://ipinfo.io/country` reveals the probe's
source IP to that external service; use it only when the operator accepts that
privacy tradeoff. Disable both the VPN tunnel and system proxy before retesting.

A TLS/Reality fallback request proves bytes reached the listener and fallback. It
does not prove authentication, outbound routing, non-TLS protocols, or throughput.
Test the fallback locally on the exit first. If the exit's own upstream is slow, a
relay test through it is also slow. Use a short-lived, access-controlled test file
from the exit only during an approved window and remove the listener afterwards.
Client delay probes may create tiny usage rows, so a panel's "users per node" count
is not equivalent to active customer traffic. Compare tunnel-interface bytes or
per-listener acknowledged bytes and use a protocol-appropriate end-to-end test.

## 12. BackPack Direct L3 And xDi

BackPack documents direct layer-3 tunneling using GRE inside selectable carriers,
including the experimental xDi ICMP carrier. See `guides/tunnels/backpack.md` and
https://github.com/AminMGMT/BackPack. Operator measurements in September 2026 found
xDi useful on some paths where TCP opened but carried no data, but ineffective on
already lossy paths and CPU-heavy on small relays. Treat those numbers as
`operator-observed`, not a universal benchmark.

Test a temporary unit with a fixed lifetime before persistence. Prefer a pinned,
checksum-verified binary copied through an approved channel. Keep setup links and
64-character tokens secret. Verify routes, MTU, CPU, packet loss, and real traffic.

## 13. GRE, SIT, And IPIP Provider Testing

Kernel protocol availability is provider-specific. One field review found SIT/6to4
blocked across three tested networks and GRE heavily rate-limited on one network,
while other paths passed. A provider saying GRE is supported does not establish its
capacity. Build reversible temporary links with an automatic cleanup timer, measure
both directions, and remove them before deciding on persistent configuration.

## 14. DNAT To An L3 Tunnel Peer

nftables DNAT may target the far-side address of an L3 tunnel, with masquerade in a
NAT postrouting chain. This can preserve a relay's public port while changing the
private path behind it. The nftables wiki confirms DNAT and masquerade semantics:
https://wiki.nftables.org/wiki-nftables/index.php/Performing_Network_Address_Translation_(NAT)

Use a dedicated table, validate the complete candidate with `nft -c -f`, preserve a
ruleset backup, verify forwarding and return routing, and never flush a remote host's
entire firewall as rollback.

## 15. Reverse xDi (Exit Dials Relay) And Link Survival

`operator-observed`, October 2026, several Iranian datacenters. In xDi the dialing side sends ICMP echo
requests and the listening side answers with echo replies. The direction matters:

- **Forward** (relay dials exit): needs ICMP from the relay's datacenter to the exit IP. Over one night
  most forward links in one fleet died together (relay-to-exit ICMP 100% filtered) while their units stayed
  `active` and logged `handshake did not complete`.
- **Reverse** (exit dials relay): needs ICMP from the exit to the relay. In the same night every reverse
  link survived. Reverse also worked for an exit whose IP was blacklisted for inbound traffic from Iran,
  and for exits that no relay could reach forward.

Build a reverse link by running `ROLE=listen` on the relay and `ROLE=dial` on the exit
(`scripts/node/bplink.sh`), then DNAT the relay's public location port to the exit's tunnel IP
(`scripts/relay/dnat.sh`, section 14). Measure candidates in both directions with
`scripts/local/bp_matrix.sh`.

Traps:
- **One dialed xDi link per exit host.** An exit that dialed two relays at the same time kept only one
  working; the other showed 100% peer loss and the log said `xdi echoes from ... carry a different tunnel's
  tag`. Tests run one at a time both passed, so test the final combination, not each link alone. Use other
  relays through a different mode (forward link, reverse backhaul, DNAT) for the same exit.
- **Dead links break live ones.** Old forward links that are still `active` on an exit keep receiving
  stray echoes and confused the new reverse link. Disable dead links on both ends before building new ones.
- **A new path can be filtered within an hour.** One reverse link ran at ~250 Mbit and carried users,
  then the relay-exit pair was blocked ~40 minutes later. Never report a fresh link as stable: re-check
  the peer ping (`scripts/node/bpstatus.sh`) and real-user bytes (`scripts/node/realuse.sh`) the next day.
- The relay's CPU grows with every xDi link it terminates; watch it at peak before adding more.
- **A source-IP allowlist, ICMP rate limit or "learned" set on the relay applies to the tunnel carrier
  too.** An ICMP-carried link that dials the relay is dropped when the exit is not on the relay's
  persistent trusted list; a dynamically learned entry disappears at the next boot, and a live `ipset add`
  is overwritten when the service re-applies its lists from the configuration it read at start (restart the
  service after editing it). Diagnosis: the exit logs `handshake did not complete` while a capture on the
  relay (`tcpdump -ni any icmp and host EXIT`) shows the echo requests arriving and the relay's counters
  for the drop rule rising. After every relay reboot run a flood ping (`ping -f -s 1200 -c 300`) to each
  tunnel peer; 0% loss is the test, not the unit state.
- **Field-confirmed again (October 2026):** four exits that already dialed one relay were each given a
  second dialed link to another relay. Every second link passed its first throughput test (35–80 Mbit)
  and was at 0 Mbit a few minutes later, while the original links survived. A short test after adding
  a second dial proves nothing; the rule holds.
- **A shared exit has one dial budget for all brands.** An exit that hosts nodes of two brands can still
  dial only one relay. Decide which brand gets it, and reach the other brand through GRE, a forward link
  or a reverse backhaul.
- **Two reverse links on one relay can steal each other's echoes.** A relay already listened for one
  exit's reverse link; a second reverse listener for another exit passed its test, then died overnight
  while its log said `xdi echoes from <the first exit> carry a different tunnel's tag`. The exit side
  still reported routine rekeys. Instead of a second link, carry the extra port over the existing link to
  a sibling exit in the same datacenter and DNAT it on from there (a small `nft` table on the sibling,
  matched on the link's interface, plus `masquerade`).
- **Too much ICMP can close a relay to xDi entirely.** One relay passed 190–220 Mbit on four reverse
  test links in a row. About 20 minutes after three persistent reverse links and a dozen test links had
  run, plain ping from every exit to the relay was at 100% loss and every xDi link on it was dead,
  including fresh tests. Add xDi links to a relay one at a time, check plain ping from abroad to the
  relay after each one, and stop at the first sign of loss. Disable what you added rather than
  restarting it in a loop, and retest the next day.
- **Dead links keep burning CPU.** A reverse link whose path had died still used about half a core on
  the relay, which was already saturated. Disable dead links on both ends as soon as they are confirmed
  dead (`scripts/node/bpstatus.sh`), not only before building new ones.

## 16. Persistent GRE Relay Links

`operator-observed`, October 2026. Plain GRE (IP protocol 47) between a relay and an exit, with the
relay's public location port DNAT-ed to the exit's tunnel address (section 14), carried real users well
on paths where TCP DNAT died and xDi was lossy:

- **No ICMP dependence and almost no CPU.** A 1-core relay that ran 60% CPU on xDi links dropped to about
  1% after its links moved to GRE; another relay forwarded ~100 Mbit at 0% CPU.
- **It depends on the datacenter first, and on each relay-exit pair after that.** December 2026 showed links
  dying one pair at a time while the same relay kept GRE to other exits of the same provider; see section 22. From one datacenter GRE reached every foreign exit (150–540 Mbit);
  another datacenter of the same country blocked GRE to every exit, and a third blocked it only after
  its IP was rotated (section 17). Measure each relay with `scripts/relay/gretest.sh` before planning.
- **No per-exit dial limit.** One exit can hold GRE links to several relays at once, unlike dialed xDi.
- Build each end with `scripts/relay/greunit.sh` (oneshot unit, MTU 1476). Delete the temporary
  `gt_*`/`st_*` test links of the same endpoint pair first, or the kernel answers `File exists`.
- GRE adds no encryption; it carries traffic that is already encrypted end to end.
- The unit pins both public IPs. When either end's IP changes, update `local`/`remote` on both ends.
- Verify with real users (`scripts/node/realuse.sh`); a GRE link that passes ping can still be rate
  limited on purpose, which shows as one exact low speed.
- **Ping the tunnel from both ends.** One link answered pings sent from the exit but lost 100% of those
  sent from the relay, and every port DNAT-ed over it was closed. Restarting the relay's GRE unit
  (`systemctl restart gre-NAME`) fixed it at once. A one-sided ping check would have reported it healthy.
  The same link failed the same way that evening; this time the relay-side restart did nothing and
  restarting the exit's unit fixed it. Restart one end, recheck from both, then restart the other.
- **A throttled relay-exit pair can be bypassed through a sibling exit.** One relay reached one exit at
  1–2 Mbit over GRE and over direct TCP alike (restarts on both ends changed nothing), while both
  machines were fast to everything else. Sending that port over the relay's healthy GRE link to another
  exit and DNAT-ing it from there to the slow exit (an `nft` table matched on the GRE interface, plus
  `masquerade`) restored the path; the sibling reached the slow exit at ~150 Mbit.
- **An old DNAT rule silently overrides a newer port-forward tunnel.** A relay got port-mode tunnels that
  listen on the location ports, but an older `nft` DNAT table for some of the same ports was still
  loaded; prerouting DNAT wins over a local listener, so those ports kept going to long-dead tunnel
  addresses and failed. After anyone changes a relay's tunnel type, list every NAT table
  (`nft list tables`) and remove rules for ports the new tunnel now owns.
- **Check the exit's own upload before blaming a tunnel.** When every relay and a foreign server too
  download slowly from one exit while its own downloads are fast, the provider has capped its upload;
  no tunnel change helps. Measure from a foreign server first, then open a ticket.

## 17. When A Relay Gets A New IP

`operator-observed`, October 2026, one datacenter that rotated the public IP of two relays three times in
two days (each change needed a reboot before the new address answered):

- On the new IPs, GRE to every exit carried nothing, ICMP from the relay to exits lost 85–100%, and bulk
  TCP from the relay to foreign servers stalled at 0 bytes, even over TLS, while small requests worked.
- Only **reverse xDi** (the exit dials the relay) passed: 100–290 Mbit to most exits. It carried real
  users for about a day, then every one of those links died in one night when ICMP from abroad to the
  relay's range was filtered too.
- Treat a rotated IP as a new relay: re-measure every mode (`gretest.sh`, `bp_matrix.sh` in both
  directions, direct download), move the DNS records, update GRE units and xDi dial addresses, and
  re-verify the next day.
- A relay whose address keeps changing should not be the only relay of any location.
- Ranges differ. A later rotation of the same relay landed in a range where GRE passed with 0% loss and
  130–200 Mbit, while another provider's new range stayed dead in every mode for days. When a new range
  fails every test, ask the provider for an address from a different range rather than waiting.
- After a change of IP, search everything that names the old address: GRE `local`/`remote` on both ends,
  xDi dial addresses on peers, DNS records, allowlists and NAT rules of other services on the same host
  (rules matching `-d OLD_IP` silently stop matching), and SSH aliases.

## 18. Sharing Port 443 Between Services (SNI Router)

`operator-observed`, October 2026. A relay already used 443 for another service's tunnel, and a webhook
relay for a messenger bot needed 443 too. nginx `stream` with `ssl_preread` split the port by TLS name
without touching the existing service:

```nginx
stream {
    map_hash_bucket_size 128;
    map $ssl_preread_server_name $up443 {
        relay.example.com 127.0.0.1:7443;   # the new HTTPS server (listen 127.0.0.1:7443 ssl proxy_protocol)
        default           127.0.0.1:4444;   # everything else, unchanged
    }
    server { listen 443; listen [::]:443; ssl_preread on; proxy_protocol on; proxy_pass $up443; }
    # strip the PROXY header again for the old service, which does not expect it
    server { listen 127.0.0.1:4444 proxy_protocol; proxy_pass 127.0.0.1:4443; }
}
```

- Move the old listener from `:443` to `127.0.0.1:4443` first (for Backhaul: `"127.0.0.1:4443=..."`), then
  start nginx; the switch costs the old service a few seconds.
- With `proxy_protocol` plus `set_real_ip_from 127.0.0.1; real_ip_header proxy_protocol;` the new server
  still sees client addresses, so `allow`/`deny` rules keep working.
- Use `nginx -t && systemctl reload nginx` afterwards; a restart drops both services.
- **Check the host firewall first.** On that relay an allowlist in the `raw` table dropped every new
  connection to 443 from unlisted sources, so the webhook provider never reached nginx. To learn the
  provider's addresses, capture SYNs before any firewall while the operator triggers a webhook:
  `tcpdump -Q in -ni any 'tcp dst port 443 and tcp[tcpflags] & tcp-syn != 0 and tcp[tcpflags] & tcp-ack == 0'`
  (print field 5 = source). If nothing arrives at all, the provider rejected the URL before connecting.

## 19. Spotting A Throttled Relay-Exit Pair, And A Stealth BackPack Cutover

`operator-observed`, October 2026. Users of one exit reported constant disconnects. The exit was idle,
the panel showed no errors, there were no core restarts, ping from both relays had 0% loss over 100
packets, and a 40 MB bulk test from the exit reached each relay at ~330 Mbit. Raw tests pointed nowhere.

The exit's own sockets showed it. Split live user connections on the exit by relay source address:

```bash
for r in RELAY1 RELAY2; do ss -tin state established "( sport = :PORT )" dst $r \
  | grep -oE "bytes_sent:[0-9]+|bytes_retrans:[0-9]+" \
  | awk -F: -v r=$r '/sent/{s+=$2} /retrans/{b+=$2} END{printf "%s retrans=%.2f%%\n", r, 100*b/(s+1)}'; done
```

One relay's users had 5x the retransmission (1.55% vs 0.33%) and moved 0.15 MB per connection against
1.2 MB on the other relay: connections dying early. In-country filtering was hurting user flows on that
pair while synthetic tests passed.

Fix without adding a foreign hop: move that relay's port from kernel DNAT to a BackPack `stealth` port
tunnel dialed by the exit (`[server]` on the relay with `ports = ["PORT=127.0.0.1:PORT"]`, `[client]` on
the exit). The order that dropped nobody:

1. Bring the tunnel up with a spare port (`"2PORT=127.0.0.1:PORT"`) and check it from two other in-country
   datacenters; add a second spare port mapped to a local `nc` sender on the exit for a bulk test.
2. Set the real port in `ports` and restart the server. The DNAT rule still catches new flows, so users
   are not affected yet.
3. Delete the DNAT and masquerade rules for that port and reload. New flows land on the tunnel, and
   conntrack keeps existing flows on the old path until they close. Do not flush conntrack.

Result: about 550 users moved over in minutes with no visible drop. Their retransmission went to ~0, and
the tunnel used 9% of one core and 170 MB RAM with 8 MB socket buffers.

When installing the tunnel binary on a new exit, a copy through a slow operator link timed out. Fetching
the same release from the project's release page on the exit, and installing it only if its SHA-256
matches the binary already running in the fleet, was faster and just as safe.

## 20. A Tunnel Server That Wedges After A Network Blip

Symptoms: a location through one relay fails every time (or a split location fails a fixed fraction of the
time) while the client side shows established connections, the unit is `active`, the panel node is
connected and the agent is quiet. The relay-side server log shows a "new control channel requested" /
"use of closed network connection" pair at the minute of the blip, and the exit-side client log shows
`dial ... operation was canceled` or `i/o timeout` to the relay's control port.

1. Prove it from a probe that is not one of the relays, with enough samples
   (`TRIES=6`; `TRIES=20` when a numgen map splits the location over two exits):
   `RELAYS="a:IP_A b:IP_B" LOCS="de:21001 nl:21002" TRIES=20 bash -s < scripts/relay/data_matrix.sh`.
2. On the relay, test each half separately against `127.0.0.1` (a local connection bypasses PREROUTING):
   the tunnel's own listener port, and the sibling's redirect port. One half at 0-70% and the other at 100% names the tunnel.
3. Restart the exit-side client of that tunnel first (cheapest). If the ratio does not move, restart the
   **relay-side server unit** of that one tunnel; only that path flaps. Re-run step 1.
4. Record which unit was restarted and the minute of the blip; if it repeats, look for the cross-border
   event first (provider, route) before blaming the tunnel software.
5. `operator-observed`, December 2026: this happened on three days out of six, on different links, also without a
   visible network event, and one link broke again two days after its restart. In these cases the relay-side
   restart alone was enough. Run step 2 from a timer on the relay every few minutes and alert below 8 of 10. Do not
   restart automatically without a limit: a restart drops that link's users, and a loop hides a capacity problem
   (`incidents.md` 89 and 101).

## 21. Failover Paths, Live Rule Changes And Retiring Links

- **Replace a live nft table in one transaction.** Back up, then check and load the same pipe:
  `{ echo "delete table ip NAME"; cat FILE; } | nft -c -f -`, then without `-c`. For one rule use
  `nft -a list chain ...` and `nft replace rule ... handle H`, and edit the persisted file too.
- **Write every `numgen` slot explicitly.** Interval keys in a replaced map crashed `nft` on one version;
  the live rules survived, which is luck, not a guarantee. Interval keys loaded fine on several relays in December
  2026, so this depends on the version: run `nft -c` first and keep explicit slots when it complains.
- **Blocked relay-exit pair.** `relay -> reachable foreign exit -> blocked exit` keeps the egress country.
  The middle host's firewall may drop forwarded packets until narrow accept rules for exactly those
  destinations exist. Bridged paths delivered much less data than direct ones: switch back when the direct
  path works and compare MB per connection.
- **Dead exit, emergency fallback.** Pointing its relay port at another exit serving the same inbound moves
  users to another country; it needs the operator's approval, saved old rules and a revert. In one trial
  synthetic tests passed while real data stayed very low, so confirm with real users.
- **UDP services (WireGuard).** If every UDP name points at one relay, one outage stops WireGuard. Include
  UDP records and forwards in failover plans. Delivered test packets are not a handshake; do not report UDP
  restored before a client connects.
- **Interrupted transport changes.** If a relay drops mid-change, write down which end was reverted and
  reconcile both ends when it returns; otherwise a mismatched backup tunnel is found days later.
- **Reconnect bursts.** Restarting a tunnel on an overloaded relay can drop your own SSH session. Check each
  end's `ActiveEnterTimestamp` afterwards and repeat only the missing half.
- **Probe with the right server name.** A Reality fallback may answer only for its own server name (a bare
  address probe fails while real clients work), and another location's destination may answer only without
  the configured name. Read each inbound's server name from the panel and pass it per location; do not
  normalise a cell that always fails.

## 22. GRE Links That Die One Pair At A Time

`operator-observed`, December 2026, four relays and about a dozen exits (`incidents.md` 98). Section 16 describes how
good GRE is when it works. This section is about how it ends.

**What was seen**

| Case | Ping over the tunnel | Data test | Public address of the exit from that relay |
|---|---|---|---|
| Dead pair | 100% loss from both ends | 0 for that leg | answers ping, direct TCP worked |
| Half-dead pair | no loss | about half fail | worked |
| Died under load | fine at 10%, dead minutes after it got 50% | 0 for that leg | direct TCP 10/10 |
| Relay without any GRE | 100% loss to every exit | none | worked |

The unit was `active` in every case. GRE packets left the relay and never reached the exit, while two other relays kept
GRE to the same exit, so the loss was on that route. The cause is not known; filtering of protocol 47 on one route is
a guess. Ping of the public address says nothing about protocol 47.

**Check one link.** Read-only:

```bash
# on the relay, then the same on the exit with the peer address swapped
ping -c 20 -i 0.2 -W 1 TUNNEL_PEER_IP
ip -s link show dev GRE_IF             # TX grows and RX does not: nothing comes back
# on the exit: do packets of this relay arrive at all?
timeout 15 tcpdump -ni any 'ip proto 47 and src host RELAY_IP' -c 20
```

Then send 20 or more data probes through **this leg only**. Add a temporary test port on the relay that maps to this
leg alone, probe it from another in-country server, and remove it. A test of the whole location hides a 10% leg.

**Repair order**

1. Take the dead leg out of the weighted map. Give its share to live legs that have headroom. Impact: new connections
   only; the old ones on the dead leg were already lost. Rollback: load the saved file again.
2. If that exit's capacity is needed, use direct DNAT to its public address with masquerade (section 6). It worked at 10/10
   and 27 to 30 Mbit in two cases. It exposes the exit address to blacklisting, and one such path was itself dead a
   few days later.
3. For a lasting fix on a relay that keeps losing GRE, build reverse xDi links (section 15). A relay that never passed
   GRE ran six of them to new exits without trouble in the first days. Add the exits to that relay's **persistent**
   source allowlist first (`incidents.md` 67).
4. Restart the GRE units of both ends once (section 16). It fixed one-sided losses in October, and did nothing for
   dead pairs in December.

**Prevention.** Run a per-link ping and a per-leg data test every few minutes and alert on each leg. Keep two transport
kinds per location, for example GRE to one exit and a reverse tunnel to another, so that one kind of block cannot
take all legs.

## 23. Weighted Splits In nftables: Forms That Load, And What A Dead Leg Costs

`operator-observed` on live relays. `PORT`, addresses and weights are placeholders.

All legs are routed addresses (GRE, xDi or public):

```nft
tcp dport 21001 counter dnat to numgen inc mod 10 map {
    0-3 : 192.0.2.2, 4-7 : 192.0.2.6, 8-9 : 192.0.2.10 } : 21001
```

Some legs are routed and some are local tunnel listeners on the relay:

```nft
table ip relay_dnat {
  chain de_a {
    tcp dport 21001 counter dnat to 192.0.2.2:21001
  }
  chain de_b {
    tcp dport 21001 counter redirect to :31001
  }
  chain pre {
    type nat hook prerouting priority dstnat - 10; policy accept;
    tcp dport 21001 numgen inc mod 20 vmap { 0-7 : jump de_a, 8-14 : jump de_b, 15-19 : accept }
  }
  chain post {
    type nat hook postrouting priority 90; policy accept;
    ip daddr 192.0.2.2 tcp dport 21001 masquerade
  }
}
```

- `accept` ends this chain, so the connection reaches whatever listens on port 21001 on the relay itself. That is the
  form for a reverse tunnel that owns the public port.
- A NAT statement that changes the port needs `tcp dport` in the **same** rule. Without it the chain did not load.
  Chains written on a single line failed too; put every rule on its own line.
- Every DNAT target needs its masquerade line. A missing line looks like a dead leg.
- When the exit listens on another port than the relay, write it after the map (`: 21009`) and test the relay port from
  outside, never the exit port.
- `counter` on every leg proves the ratio: compare the counters after a few hundred connections.
- Check with `nft -c -f FILE`, then replace in one transaction (section 21). Open connections keep their mapping.

**Read the failure ratio.** A split gives a dead leg exactly its weight:

| Observed on the location | Suspect |
|---|---|
| about 90% | the 10% leg; needs 40 or more probes to see |
| about 70% | the 30% leg (28/40 measured) |
| about 50% | a 50% leg, or one of two DNS addresses |
| about 30% | a 65 to 70% leg (11/40 measured) |
| 18/20, then 20/20 | noise; repeat before acting |

Five probes are not enough. A location that read 3/5 was put down to noise; the next day a 30% leg was found dead.

Weights drift apart between relays. After each change write one line per relay and location with the legs and their
shares, and compare them once a week. One relay was found still sending half of a location to each of two overloaded
exits a week after the others had been changed.

## 24. An Exit That Must Reach An Address Inside The Country

An exit sometimes calls a service hosted in Iran, for example a payment or bot endpoint, and that path is filtered or
lossy (24% timeouts in one case, `incidents.md` 110). Send only that address through an existing tunnel to a relay:

1. `dig +short NAME` from the exit **and** from a relay. Route **every** address, not only the first.
2. On the exit: `ip route replace SERVICE_IP/32 dev TUNNEL_IF`. Impact: only this destination. Rollback:
   `ip route del SERVICE_IP/32 dev TUNNEL_IF`.
3. On the relay: forwarding on, plus masquerade for that address and port only:
   `ip saddr TUNNEL_PEER_IP ip daddr SERVICE_IP tcp dport 443 masquerade`.
4. If the relay runs a source allowlist, add the exit's tunnel address to its persistent file. A filter in the `raw` table
   drops forwarded packets too, before any NAT or forward rule.
5. Make the route survive: an `ExecStartPost=` line in a drop-in for the tunnel unit. A route bound to the tunnel
   interface disappears when the interface is recreated.
6. Test 20 requests, and put the resolved addresses into a check, because the route goes stale when DNS changes.

## 25. A Path Where Only TCP Is Throttled: Hysteria2 Port Forward With Relay Fallback

`operator-observed`, December 2026. A new dedicated server in an Iranian datacenter was to carry one reseller's
location directly to its exit in Germany. Ping was clean (72 ms, 0% loss) and upload to the exit ran at 3 Gbit, yet
every download from that German provider was near zero. Measure each layer before picking a tunnel; the obvious
choices all failed here:

| Test from the Iranian server (exit sends, Iran receives) | Result |
|---|---|
| TCP, 1 stream / 8 / 32 streams (`iperf3 -R -P N`) | 2 / 3.8 / 3.2 Mbit in total: a per-host-pair TCP policer, so more streams or a connection pool do not help |
| Plain DNAT, GRE or Backhaul over TCP to the exit | same TCP path, same ~2 Mbit (checked with a real VLESS client: 1 Mbit down) |
| Backhaul v0.7.2, pool 8, measured with `iperf3 -R` through the tunnel (1 / 8 streams) | `tcp` 0.3 / 3.5 Mbit, `tcpmux` 1.7 / 8.4 Mbit, `wsmux` 0: mux spreads a little load, but the policer still wins |
| CDN in front of the exit | ~0 down |
| UDP (`iperf3 -R -u -b 500M -l 1300`) | 460 Mbit, at 900M about 800: UDP was not throttled |
| Plain WireGuard | the handshake left Iran and the exit answered, but the reply never arrived (captured on both ends): DPI drops WireGuard replies |
| Hysteria2 with `salamander` obfs, TCP forwarded through it | 842 Mbit down on 1 stream, 920 on 4, 672 up |
| Through two in-country relays instead (DNAT, earlier design) | 160 to 220 Mbit down, ~100 up |
| BackPack `wss` (stealth+, pool 32) to a VM in the same datacenter, real VLESS through it | 21 to 35 Mbit on one stream, ~80 Mbit in total with 16 parallel downloads |
| Hysteria2 to that VM, same real VLESS test | 115 Mbit on one stream, 755 Mbit in total with 16 streams; 385 to 510 Mbit measured from two in-country relays (one relay gave 90) |

Also check other foreign hosts from the same server: here other European providers gave ~55 Mbit, so the policer was
on the route to that one provider, not all international traffic. A download test from public speed files
(`curl -o /dev/null -w '%{speed_download}'`) against the provider's own speed servers shows this in a minute and is
the quickest relay-candidate test: near zero from the exit's provider means the server cannot be a relay for it by TCP.

Build (official `apernet/hysteria` release, SHA-256 checked against the release digest):

- Exit: `hysteria server` on a spare UDP port, self-signed certificate, `obfs: {type: salamander}`, password auth,
  and `acl: inline: [direct(127.0.0.1/32), reject(all)]` so the tunnel can only reach local services.
- Iranian server: `hysteria client` with `tls.insecure: true` plus `pinSHA256` of that certificate, and
  `tcpForwarding: [{listen: ENTRY_IP:PORT, remote: 127.0.0.1:PORT}]`. The user's Xray traffic passes through unchanged.
- Raise `net.core.rmem_max`/`wmem_max` to 32 MiB and the QUIC receive windows to 16/32 MiB; the defaults cap a single
  stream well below the link.
- A local listener goes through the host's `input` chain, unlike DNAT, which goes through `forward`. On a host with an
  input policy of drop, add an accept for exactly that address and port, or users time out while every test run on the
  host itself passes.

Cutover without dropping anyone: start the client on a spare local port and test it, then move it to the real port while
the old DNAT still catches new flows, then delete the DNAT table. Conntrack keeps existing flows on the old path.

Keep the old path as an automatic fallback. A timer every 20 seconds makes a TLS request to the entry port from the
host itself (locally generated traffic skips the prerouting DNAT, so it reaches the tunnel listener): after 3 failures
it loads the old DNAT table, which takes new connections ahead of the listener; after one success it deletes it.
Tested: tunnel stopped, fallback on in about 60 seconds and users served through the relays; tunnel started, fallback off
within 20 seconds. The entry still counts as one relay, so keep a second relay in DNS for the location.

The UDP path is new and unproven: re-check its speed and real-user bytes after 24 hours, since some paths are
filtered soon after they start carrying traffic.

A seller or another operator may say a given TCP tunnel is the best on their network. Measure it with the real client first; here the
recommended one carried ~80 Mbit in total against 755 for Hysteria2 on the same VM. Keep the entry a single hop: the Iranian VM
runs the Hysteria2 client and listens on the user port, so no relay sits in the user path.

All ten BackPack transports were also measured one at a time between an Iranian VM and a Hetzner exit whose TCP is throttled (a Python
server sending zeros through `ports = ["LOCAL=127.0.0.1:PORT"]`, 1 and 8 parallel connections, direct path, no GRE):

| Transport | 1 connection | 8 connections |
|---|---|---|
| tcp | 61 Mbit | 50 Mbit |
| tcpmux | 44 | 37 |
| stealth | 29 | 43 |
| wss | 7 | 40 |
| wssmux | 14 | 52 |
| ws, wsmux (no TLS) | 0 | 0 |
| kcp | 0.2 | 1.2 |
| udp, quic | never connected | never connected |

Reading: plain WebSocket is dropped on that path while the same WebSocket inside TLS passes; every TCP-based transport is stuck near
the same 40 to 60 Mbit, so the limit is the path and not the transport; the UDP-based ones fail on exactly the hosts where a QUIC tunnel
also stalls after the handshake. A transport benchmark that stops at the first working transport hides this: run all of them before
choosing, and try a GRE or other non-TCP encapsulation next when everything TCP sits at the same low number.

The same ten transports over a GRE link between the two hosts (client dials the GRE inner address, own key and /30, MTU 1400):

| Path | pure TCP 1 / 8 streams | tcp | tcpmux | stealth | wss | wssmux | quic | kcp | udp |
|---|---|---|---|---|---|---|---|---|---|
| direct | 38 / 77 Mbit | 61 / 50 | 44 / 37 | 29 / 43 | 7 / 40 | 14 / 52 | no | 0.2 / 1.2 | no |
| GRE | 287 / 1190 Mbit | 1142 / 1167 | 1090 / 1297 | 284 / 1204 | 156 / 1149 | 224 / 1269 | 373 / 407 | 1.5 / 14 | no |

GRE removed the TCP limit completely: the host that carried 38 Mbit of plain TCP carried 1.19 Gbit through GRE, and even plain WebSocket
(`ws`, zero on the direct path) reached 1.17 Gbit with 8 connections. Inside GRE, plain `tcp` and `tcpmux` are the fastest and need no TLS;
`ws`, `wss`, `wsmux`, `wssmux` and `stealth` start slow on a single connection (150 to 290 Mbit) and catch up only with several. Before
building Hysteria or any UDP tunnel for a throttled TCP path, check whether the host already accepts GRE (protocol 47) from the relay:
it is one `ip tunnel add` on each side, needs no new software, and keeps TCP semantics for the panel and the node.

GRE was then built from the Iranian VM to every foreign exit and each link measured against the direct path (exit sends, 1 / 8 streams):
the two throttled Hetzner exits went from 5 to 38 Mbit (1 stream) to about 285 Mbit and from 47 to 60 Mbit (8 streams) to 1.2 to 1.4 Gbit;
three non-throttled exits gave the same speed either way; one exit in another region was worse over GRE (24 / 133 against 64 / 523 Mbit); and
one exit whose only Iranian-reachable address is a secondary IP received the GRE packets and answered, but the replies were lost on the way
back, so that link could not be used. Decide per exit by measuring both paths: use GRE only where it wins, leave the rest direct, and delete
the links that are not used. Weights used afterwards for that location: 80 / 20 over the two GRE exits through one `numgen` DNAT with a masquerade
on the inner /30 addresses.

An exit can disappear from the whole country in a few hours without any change on our side: one Hetzner exit outside Europe answered
nothing from every Iranian vantage point (ping, TLS and even the GRE links to it) while it was fine from abroad and from a European exit, and
its port saw almost no new connections. A relay-side TLS test that passed the evening before had hidden nothing; the block simply came later.
The quick fix that worked is a bounce: pick a European exit that still reaches it, give that exit a DNAT on a spare port (own nft table, a
`DOCKER-USER` accept for the pair because Docker hosts drop forwards, a small systemd unit so it survives a reboot), then point every entry's
DNAT for that location at the bounce port instead of the blocked IP (masquerade on each entry, one backup and one `nft -c` per file). The
exit's established connections went from 8 to about 860 within a minute. Check every location by ping and TLS from two in-country vantage
points after each day with a quiet user count, not only after a change.

When an exit's IP is blocked from Iran, a reverse tunnel removes the problem and the bounce through another exit: the exit dials the Iranian entry
(server side in Iran listens on the control port and on the user port, client side on the exit forwards to the local inbound), and the block only
touches the Iran-to-exit direction. TCP from the four blocked or bounced exits to the entry still completed (even with ping failing). Measured
(Mbit, 1 / 8 connections) from each exit to the entry: tcp 640 to 1130 / 740 to 3400, tcpmux 650 to 1020 / 780 to 2900, wssmux 60 to 220 / 500 to 1400,
wss 40 to 135 / 290 to 810. tcpmux was chosen: single-connection speed of tcp with far fewer sockets for thousands of users. A TLS test on the
entry's loopback before removing the old DNAT, then removing it, left the location working at once (handshake 0.10 to 0.24 s instead of 0.19 to
0.46 s through a bounce). UDP tunnels like Hysteria cannot do this, because they need the Iranian side to start the session. The Hetzner
Germany exits were the exception: even reverse TCP from them was throttled, so those stay on the GRE path.

Set `quic.maxIncomingStreams` when Hysteria2 carries a TCP port forward for many users. The server default is 1024 and every user connection is
one stream, so the tunnel works for a day and then fails for everyone at once when the connection count passes it: both services stay `active`,
the log fills with `too many open streams`, and TLS through the entry returns 000. A restart only helps until the count climbs back (about two
minutes here); raising the limit to 16384 on the server fixed it at about 1,700 connections. Alert on that log line, and probe the forwarded
port itself instead of the service state.

Same path, all candidates measured side by side on spare ports (Mbit, 1 / 16 connections): Hysteria2 845 / 921; direct wss 5 / 47, wssmux 107 / 130,
tcpmux 45 / 79; inside a GRE link wss 145 / 2219, wssmux 278 / 1964, tcpmux 1345 / 3237. These are short synthetic downloads, so use them to rank
the options, not as a promise. WebSocket is worth choosing here only inside GRE.

Build an end-to-end check from the customer's own subscription link, not from the core config. Locations can differ (one had VLESS `encryption`
set and others used `flow=xtls-rprx-vision`), and a client that leaves such a field out fails in a way that looks like a dead exit. Open a normal
site and a Google address separately through every exit: sites that the core sends through a shared WARP outbound can be dead on two exits while
the node is `connected`, TLS probes pass and everything else loads. Give such a rule a fallback to the direct outbound.

A path can complete every handshake and still be useless. Two locations that an entry forwarded with plain DNAT passed TLS probes and small pages
10 of 10, but real downloads stopped at about 0.1 MB, while the same exits through a reverse tunnel kept going. Include a download of several MB
in every path check, record the HTTP code (a 429 from the test site also shows as zero speed), and repeat it, alternating the two paths.

A failover watchdog can be the instability. One that restarted the primary tunnel on each alarm and switched back after three good minutes kept a
failing tunnel in rotation and cut every user twelve times in five hours, while each single check looked healthy. Fail over once and stay there,
tell the operator, and let a person decide about going back; never restart a tunnel that still carries users just because a probe failed. When a
customer says "not stable", count the failovers and tunnel reconnects in the logs before running another speed test.


A reverse tcpmux tunnel that was fast for a few thousand connections can stall once one location carries far more. With about 19,000 user
connections over 2,600 pooled tunnel connections to a Hetzner Germany exit, every handshake and small page still passed, but real downloads
through the customer's config were 0 MB in eight tries; an hour earlier, with about 4,000 connections, the same tunnel gave 53 to 193 Mbit.
A GRE link between the same two hosts with plain DNAT and MSS clamping, tested on a spare port in the same run, gave 86 to 126 Mbit, and after
users moved to it they pulled about 525 Mbit. Re-test with a real download when a location's connection count grows several times, compare a GRE
path on a spare port before moving users, and keep the old tunnel listening on another port as the standby.

The same evening a direct BackPack wssmux tunnel between the same hosts was tried under the full load: it was as fast as GRE while empty
(92 to 152 Mbit), but with the same 25,000 user connections the entry's total traffic fell from about 620 to 340 Mbit, the tunnel process used
more than three cores and its memory grew from 1.5 to 3.2 GB in twelve minutes, and real downloads through it gave 0 to 2 Mbit while GRE on a
spare port gave 103 to 167 Mbit. Users went back to GRE after twelve minutes and traffic recovered within one. A multiplexing user-space
tunnel that wins an empty test can still lose under load: switch under real load for a few minutes, watch total traffic and the tunnel's CPU
and memory, and have the return script ready before the switch.

## 26. Backup Relays That Pass Health Checks But Carry Nothing

A failover design is only as good as its backups. In one review every backup relay answered the TCP health check on every
location port, so the DNS failover groups showed all backups "up", yet a real client through them downloaded 0 to 5 Mbit for
the busiest locations. Causes found on the same day:

- Weighted `numgen` splits still sent a share to exits that had been retired, so some connections died at random (see §23).
- Rules still pointed at GRE inner addresses of links that had 100% loss for weeks; the port stayed open on the relay because
  the DNAT accepted the SYN, so a port check cannot see it.
- Direct DNAT from the backup relay to some cloud exits was throttled at peak hours while the main entry's own tunnels were fine.

What worked: let one healthy exit dial a reverse multiplexed tunnel into each backup relay and expose one relay-local port per
location; that exit serves its own location locally and forwards the others to their exits over its fast datacenter links.
Point the backup relay's location ports at those local ports with `redirect`, keep the old rules commented in the file, and
keep the direct paths that measured well. Through the backups, sites then loaded 10/10 for every location (before: 0/10 to
7/10 on several), and the worst locations went from 0 to tens of Mbit. Each relay-location pair still needs its own measurement:
the same reverse tunnel was slower than the main entry's own paths, and one location was faster direct on one backup and
faster through the tunnel on the other.

Rules for the next review:

- Test backups with a real client on the real location port, never with the health check alone, and repeat at peak hours.
- Run the client inside the country. A test client on a foreign server measured the same backup paths at 100 to 150 Mbit
  while an in-country client saw 2 to 20 Mbit at the same hour; only the in-country result predicts what users get.
- A temporary test user with a small data limit runs out halfway through a large matrix and every later path reads 0: give it
  enough quota, or check its status when all results suddenly drop to zero.
- After a cleanup, disable dead GRE units and retired reverse tunnels (keep their files and a rollback note); dead links make
  monitoring noisy and hide the alerts that matter.
- Monitoring that compares live firewall rules with the boot file should ignore commented lines; a file full of `# moved ...`
  notes looked like drift although the live rules matched the file exactly.

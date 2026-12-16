# Gaming and DNS services next to a VPN

How to run and repair a gaming or "smart DNS" service beside a VPN fleet: measuring latency, jitter and loss,
WireGuard for games, dnsdist with an SNI proxy, encrypted DNS on phones, port 53 abuse, customers whose address changes,
and what may honestly be promised.

Labels: **verified** = read in the upstream docs or source on 2026-12-16. `operator-observed` = seen in production.
**(verify)** = check on your version or device. The configuration below was checked against the documentation, not run as
a whole: test it on a spare port first.

Related: relays and WireGuard through them in [tunnels.md](tunnels.md), conntrack and host limits in
[capacity.md](capacity.md), filtering tests in [iran-filtering.md](iran-filtering.md), attacks in
[ddos.md](../guides/security/ddos.md).

## Contents

1. First five minutes
2. Which service solves which problem
3. Latency, jitter, loss: measure them properly
4. WireGuard for games
5. Smart DNS: how it works and where it breaks
6. dnsdist: install and base configuration
7. The SNI proxy
8. Port 53 abuse and amplification
9. DoT and DoH
10. Phones and desktops: iOS, Android, Windows
11. Customers whose address changes
12. Which names to proxy, and which never
13. Capacity, failover, monitoring
14. Troubleshooting
15. What to tell customers
16. Sources

## 1. First five minutes

Run from a line **inside the country**, not from a datacenter abroad, and not through a local VPN or proxy. A
workstation proxy once produced a full table of wrong results.

```bash
D=203.0.113.53                                   # your DNS entry
dig @$D game.example.com +time=2 +tries=1        # plain UDP
dig @$D game.example.com +tcp +time=3 +tries=1
dig @$D -p 853 +tls +tls-hostname=dns.example.com game.example.com    # dig 9.18 or later
dig @dns.example.com +https game.example.com
for i in $(seq 1 20); do dig @$D "x$i.example.com" +time=2 +tries=1 | grep -c 'status:'; done | sort | uniq -c
curl -sS -o /dev/null -w '%{http_code} %{remote_ip} tls=%{time_appconnect}\n' \
  --connect-to ::$D:443 https://store.example.com/          # does the SNI proxy pass this name?
```

| Result | Meaning |
|---|---|
| UDP times out, TCP and TLS work | this address is not registered, or port 53 is interfered with on the way |
| cached names answer, the 20 fresh names mostly fail | the path from the entry to the recursor is broken (section 13) |
| the answer is the proxy address, then TLS is refused | customer address not allowed on the proxy (section 11) |
| the answer is the real address | the name is not on the list, or the device uses another resolver |
| everything works here, not on the phone | a VPN, Private DNS or a router resolver is in use (section 10) |

## 2. Which service solves which problem

| Problem | Smart DNS | VPN (WireGuard) | Neither |
|---|---|---|---|
| Store, login or download refused because of the country | yes, for TLS traffic with a server name | yes | |
| Game traffic itself blocked by country | no, when the game uses UDP or bare addresses | yes | |
| High ping because of a detour in routing | no | sometimes, when the tunnel has a better route | |
| High ping because of distance | no | no | choose a closer game server |
| Loss on the customer's own Wi-Fi or mobile cell | no | no | cable, 5 GHz, other operator |
| Account banned or region locked to the payment method | no | no | the game's support |

DNS answers **where** to connect. It never carries the game's packets. Only names that the DNS points at your proxy go
through your server.

## 3. Latency, jitter, loss: measure them properly

| Term | Meaning | Player feels |
|---|---|---|
| latency (RTT) | time there and back | constant delay |
| jitter | how much it changes from packet to packet | teleporting, rubber-banding |
| loss | packets that never arrive | missed hits, freezes, disconnect |

A steady 90 ms plays better than 50 ms with spikes to 200. An average hides this. Record the median, the 95th percentile
and the loss. As a rule of thumb for shooters: jitter under 10 ms, loss under 0.5 percent. Those are working targets,
not a standard.

```bash
ping -i 0.2 -c 300 198.51.100.10 | tail -2       # mdev is a rough jitter figure
mtr -rwzbc 200 198.51.100.10                     # ICMP path
mtr -rwzbc 200 --udp -P 51820 198.51.100.10      # UDP path
# a game-like stream: 20 ms steps, small packets, both directions, one-way figures
irtt server                                      # on your own test server, UDP 2112, add --hmac=SECRET
irtt client -i 20ms -l 150 -d 3m 198.51.100.10
iperf3 -u -b 500k -l 150 -t 180 -c 198.51.100.10 # jitter and loss; repeat with -R
```

Traps:

- **Loss on one middle hop is not loss** when the last hop is clean: routers answer ICMP slowly on purpose.
- **Short UDP tests lie.** `operator-observed`: on some lines into and out of the country the first 3 packets or so of
  each UDP flow pass and the rest is dropped. "UDP is open" was wrong. Run 3 minutes and look at loss over time.
- Measure at the hour of the complaint, usually the evening, on the same operator as the customer.
- Measure under load. If ping rises from 60 to 400 ms during a download, it is a full queue (bufferbloat) on the
  customer's line or the relay, not distance.
- Compare three paths: customer direct, customer through the tunnel, server to the game server. The tunnel can only
  help when the sum of the last two is lower than the first.
- Many game servers do not answer ping. Use the in-game network graph or another address in the same region.

## 4. WireGuard for games

Why WireGuard: it carries UDP without a TCP layer around it. A tunnel inside TCP turns one lost packet into a pause for
everything behind it. If UDP is blocked and the relay path is TCP (`tunnels.md` section 10), games work but jitter
rises. Say so before selling.

| Setting | Value | Why |
|---|---|---|
| `MTU` (client) | 1420 is the usual ceiling on a clean 1500 line; start with **1280** on mobile and through relays | WireGuard adds 60 bytes on IPv4, 80 on IPv6; another tunnel takes more |
| `PersistentKeepalive` | 25 on the client | off by default; 25 s is the upstream suggestion behind NAT (**verified**) |
| `AllowedIPs` | `0.0.0.0/0, ::/0`, or only the game networks | split tunnelling keeps local apps fast but breaks when a game moves networks |
| `DNS` | a resolver reachable **inside** the tunnel | otherwise answers fit the customer's country, not the exit |
| keys | one pair per device | one endpoint per peer: two devices disconnect each other |

Find the MTU instead of guessing:

```bash
# largest packet that passes without fragments; add 28 for the path MTU, subtract 60 (IPv4) for WireGuard
for s in 1472 1440 1412 1380 1340 1300 1252; do ping -M do -c 2 -W 2 -s $s 198.51.100.10 >/dev/null 2>&1 && { echo "$s ok"; break; }; done
```

Login works and the match never loads, or pages hang halfway: MTU. A handshake that works and then nothing: UDP cut
after the first packets.

Server side:

```bash
wg show wg0 latest-handshakes       # older than about 3 minutes with traffic = dead
wg show wg0 transfer                # received grows and sent does not = return path
tcpdump -ni eth0 -c 40 'udp port 51820'
nstat -az UdpRcvbufErrors UdpSndbufErrors
```

- **A handshake is not proof.** Test real traffic for at least 3 minutes from a real in-country access line before a
  route goes on sale. Datacenter lines in the country are filtered differently from mobile lines.
- NAT type: players who host or use voice chat need stable UDP mapping. Plain Linux masquerade usually gives a
  "moderate" or "strict" NAT. Say so; do not open port ranges for one customer without a limit.
- Conntrack: idle UDP entries end after 30 s, replied streams after 120 s by default
  (`sysctl net.netfilter.nf_conntrack_udp_timeout net.netfilter.nf_conntrack_udp_timeout_stream`). The 25 s keepalive
  stays below both.
- Tunnel names, QR codes and files: [bot-panel-integration.md](bot-panel-integration.md) section 8.

## 5. Smart DNS: how it works and where it breaks

```text
phone --DNS--> entry (dnsdist) --> recursor with the rule list --> answer = proxy address   (names on the list)
                                                              --> answer = real address    (everything else)
phone --TLS 443, SNI=store.example.com--> SNI proxy --> own clean recursor --> real server
```

| Part | Must | If not |
|---|---|---|
| entry | answer customers only | open resolver, section 8 |
| policy recursor | rewrite listed names, block their AAAA and HTTPS records | IPv6 or HTTP/3 goes around the proxy |
| proxy | accept customers only, read the SNI, resolve the name **with a separate recursor without rules** | with the rewriting recursor it connects to itself in a loop |

It cannot carry: UDP game traffic, names without SNI, traffic with encrypted ClientHello, connections to bare addresses,
or services on their own ports. QUIC (UDP 443) must be refused on the proxy address, so that apps fall back to TCP.

## 6. dnsdist: install and base configuration

[dnsdist](https://www.dnsdist.org/) is the PowerDNS front end for DNS. GPL-2.0, maintained, newest stable
tag on 2026-12-16 is 2.1.4 (2026-11-09). Take it from your distribution or the official PowerDNS package repository, not from a script.

| Item | Value |
|---|---|
| Configuration | `/etc/dnsdist/dnsdist.conf` (Lua); version 2 also reads YAML |
| Default listen | `127.0.0.1:53` only (**verified**) |
| Default ACL | loopback, RFC 1918, 100.64.0.0/10, link-local. All other sources are dropped. It covers UDP, TCP, DoT and DoH (**verified**) |
| Check | `dnsdist --check-config -C /etc/dnsdist/dnsdist.conf`, non-zero exit on errors |
| Console | `dnsdist -c`, needs `controlSocket` and `setKey`; do not pass the key on the command line |
| Service | `systemctl status dnsdist`; logs in `journalctl -u dnsdist` |

```lua
-- /etc/dnsdist/dnsdist.conf on an entry. 203.0.113.53 = this server, 10.10.0.2 = recursor through the tunnel
setLocal('203.0.113.53:53')
controlSocket('127.0.0.1:5199')
setKey('PASTE_THE_OUTPUT_OF_makeKey()')

setACLFromFile('/etc/dnsdist/customers.acl')     -- one address or network per line, # for comments
addACL('127.0.0.0/8')

newServer({address='10.10.0.2:53',    name='exit-de-tunnel', order=1, checkName='example.com.'})
newServer({address='198.51.100.53:53', name='exit-nl-direct', order=2, checkName='example.com.'})
setServerPolicy(firstAvailable)                  -- lowest order that is up

pc = newPacketCache(100000, {maxTTL=3600, minTTL=0, staleTTL=60})
getPool(''):setCache(pc)
setStaleCacheEntriesTTL(3600)                    -- answer from old cache while every backend is down

addAction(QTypeRule(DNSQType.ANY), RCodeAction(DNSRCode.REFUSED))
addAction(AndRule({TCPRule(false), MaxQPSIPRule(50, 32, 56, 100)}), TCAction())

local dbr = dynBlockRulesGroup()
dbr:setQueryRate(200, 10, 'query rate', 60)
dbr:setRCodeRate(DNSRCode.NXDOMAIN, 50, 10, 'nxdomain rate', 60)
dbr:setResponseByteRate(100000, 10, 'response bytes', 60)
dbr:excludeRange({'127.0.0.0/8', '10.10.0.0/24'})
function maintenance() dbr:apply() end
```

```bash
cp -a /etc/dnsdist/dnsdist.conf /etc/dnsdist/dnsdist.conf.$(date +%F-%H%M)
dnsdist --check-config -C /etc/dnsdist/dnsdist.conf && systemctl restart dnsdist && dig @203.0.113.53 example.com +short
# impact: about 1 s without answers and an empty cache. Rollback: copy the dated file back, restart.
```

Daily commands in the console (`dnsdist -c`): `showServers()`, `showACL()`, `topClients(20)`, `topQueries(20)`,
`showDynBlocks()`, `clearDynBlocks()`, `getPool(''):getCache():printStats()`, `showTLSErrorCounters()`.

- **Change customers without a restart:** write the new file next to the old one, rename it, then run
  `dnsdist -e "setACLFromFile('/etc/dnsdist/customers.acl')"`. This call
  **replaces** the list: loopback has to be in the file too.
- **Keep the last good list.** If the control plane is down or returns an empty list, change nothing and alert. An
  empty list cuts every customer.
- The per-address limits hit relays and carrier NAT first. Thousands of mobile customers can share one address. Start
  high, watch `topClients()`, then lower.
- At an exit that receives queries through a tunnel, all of them can come from one address. Exempt it, or the limit
  turns into an outage.

## 7. The SNI proxy

nginx with the stream module. `ssl_preread` is not built in by default (`--with-stream_ssl_preread_module`,
**verified**). Check with `nginx -V 2>&1 | tr ' ' '\n' | grep ssl_preread`. Sharing 443 with another service:
[tunnels.md](tunnels.md) section 18.

```nginx
worker_rlimit_nofile 65536;
events { worker_connections 8192; }
stream {
    map_hash_bucket_size 128;                     # long names stop nginx with the default
    resolver 127.0.0.1:5301 ipv6=off valid=60s;   # the recursor WITHOUT rewrite rules
    map $ssl_preread_server_name $target {
        hostnames;
        default              "";                  # unknown names are not proxied
        store.example.com    $ssl_preread_server_name:443;
        *.login.example.com  $ssl_preread_server_name:443;
    }
    server {
        listen 203.0.113.53:443;
        ssl_preread on;
        proxy_connect_timeout 5s;
        proxy_timeout 10m;
        proxy_pass $target;
    }
}
```

- Never use `default $ssl_preread_server_name:443`. That is an open proxy, and others will find it.
- Address control belongs in the firewall, where it can change without a reload:

```bash
nft add table inet smartdns
nft 'add set inet smartdns allowed { type ipv4_addr; flags timeout; }'
nft 'add chain inet smartdns in { type filter hook input priority -5; policy accept; }'
nft 'add rule inet smartdns in ip daddr 203.0.113.53 udp dport 443 reject'
nft 'add rule inet smartdns in ip daddr 203.0.113.53 tcp dport { 80, 443 } ip saddr != @allowed drop'
nft 'add element inet smartdns allowed { 198.51.100.77 timeout 12h }'
# impact: only listed customers reach 80 and 443 on this address. Fill the set BEFORE the drop rule.
# rollback: nft delete table inet smartdns
```

- This needs its own address. On an address that also serves VPN users on 443, the drop rule cuts them.
- `nginx -t && systemctl reload nginx` is graceful: old sessions finish on the old workers.

## 8. Port 53 abuse and amplification

A resolver that answers everybody is used to attack others: a small query with a forged source gives a large answer to
the victim. CISA lists DNS at 28 to 54 times the query size. RFC 5358 (BCP 140): do not offer recursion to external
networks, use address lists.

Is mine open? Ask from an address that is **not** a customer. The right result is a timeout:

```bash
dig @203.0.113.53 example.com +time=2 +tries=1
dig @203.0.113.53 version.bind chaos txt +time=2 +tries=1
tcpdump -ni eth0 -c 200 'udp src port 53' | awk '{print $5}' | cut -d. -f1-4 | sort | uniq -c | sort -rn | head
```

| Layer | Measure | Note |
|---|---|---|
| 1 | ACL: customers only | the one that matters; non-customers get **no** answer, because REFUSED is an answer to a forged source too |
| 2 | refuse `ANY` | RFC 8482 allows short answers to ANY |
| 3 | per-address limit on UDP, then `TCAction()` | a real client repeats over TCP, a forged source cannot |
| 4 | limit the answer size on UDP | `setPayloadSizeOnSelfGeneratedAnswers` covers only dnsdist's own answers; on the PowerDNS recursor `udp-truncation-threshold` is 1232 by default, do not raise it |
| 5 | dynamic blocks | section 6; also catches a customer with an infected device |
| 6 | provider filter | when the port itself is full, the host cannot help ([ddos.md](../guides/security/ddos.md)) |

DoT and DoH run over TCP. A forged source cannot finish the handshake, so they cannot be used for amplification. That
is why they can be open to unknown addresses while port 53 stays closed.

**Already being abused?** `nft` counters or `topClients()` show the victims. Close the ACL first. Do not block the
victims one by one: the addresses are forged and change. Impact of closing: customers with an unregistered address lose
DNS. Rollback: `addACL()` for the affected network.

Random names under one domain (`a8f3.example.com`, `k2q9.example.com`) are an attack on that domain through your
recursor. Limit by NXDOMAIN rate as in section 6.

## 9. DoT and DoH

```lua
addTLSLocal('203.0.113.53', '/etc/dnsdist/tls/fullchain.pem', '/etc/dnsdist/tls/key.pem')
addDOHLocal('203.0.113.54', '/etc/dnsdist/tls/fullchain.pem', '/etc/dnsdist/tls/key.pem',
            '/dns-query', {exactPathMatching=false})           -- also accepts /dns-query/<credential>
```

- Build support: `dnsdist --version` must show `dns-over-tls` and `dns-over-https(nghttp2)` (**verified**).
- dnsdist no longer starts as root. A certificate that only root can read breaks it after the next renewal. Copy the
  files with a deploy hook, then `dnsdist -c` and `reloadAllCertificates()`. Check the date from outside:
  `openssl s_client -connect dns.example.com:853 -servername dns.example.com </dev/null | openssl x509 -noout -enddate`.
- **The ACL covers DoT and DoH as well.** To open them for roaming phones but keep port 53 closed, open the ACL and put
  this rule first (dnsdist 2.1 or later for `IncomingProtocolRule`, **verified**):

```lua
setACL({'0.0.0.0/0', '::/0'})
customers = newNMG(); customers:addMask('198.51.100.77/32')    -- fill from your own file
addAction(AndRule({OrRule({IncomingProtocolRule('DoUDP'), IncomingProtocolRule('DoTCP')}),
                   NotRule(NetmaskGroupRule(customers))}), DropAction())
```

  Mistakes here open port 53 to the world. Run the test in section 8 right after. A second dnsdist process for DoT and
  DoH is the safer split.
- **A credential in the DoH path** (`https://dns.example.com/dns-query/<random>`) tells customers apart without an
  address. Match with `HTTPPathRule` or `HTTPPathRegexRule`. It is a secret: it stands in the profile in clear text and
  in web logs. Use one per device, at least 128 random bits, revocable, shown once.
- DoT has no path. Use one host name per customer under a wildcard certificate (`k7x2.dns.example.com`) and match with
  `SNIRule`. The name is visible on the network.
- 443 on the SNI proxy address is taken. DoH needs its own address or a place in the name map.
- A DoH name can be filtered like any other. Test from inside the country on each operator ([iran-filtering.md](iran-filtering.md)).

## 10. Phones and desktops: iOS, Android, Windows

| System | Plain DNS | Encrypted DNS | Notes |
|---|---|---|---|
| iOS, iPadOS | per Wi-Fi network by hand; **not** for mobile data | configuration profile, DoH or DoT, iOS 14+ | below |
| Android 9+ | per Wi-Fi network | Settings, Private DNS: a **host name**, DoT only; addresses are refused | no DoH template field |
| Windows 11 | per adapter | DoH: `Add-DnsClientDohServerAddress -ServerAddress IP -DohTemplate URL -AllowFallbackToUdp $False -AutoUpgrade $True` | the server address must be set on the adapter too |
| Consoles | by hand, mostly IPv4 only **(verify)** | none | register the console's own line; a phone on mobile data registers the wrong address |
| Router | for the whole house | depends on the model | one address to register |

**iOS profile.** Payload `com.apple.dnsSettings.managed`. **Verified** in Apple's published schema:

| Key or fact | Value |
|---|---|
| `DNSProtocol` | `HTTPS` or `TLS` only. A plain DNS address cannot be put in a profile |
| `ServerURL` / `ServerName` | DoH address / DoT name for the certificate check |
| `ServerAddresses` | optional; without it the phone first looks the name up with the network's resolver. **Fill it in** |
| `SupplementalMatchDomains` | only these domains and their subdomains use the server; without it, all |
| `AllowFailover` | iOS 26+, default false: whether the phone may fall back to the normal resolver |
| `OnDemandRules` | switch by Wi-Fi name, interface type or a probe URL |
| `ProhibitDisablement` | supervised devices only. You cannot lock it on a customer's phone |
| Installed by hand | allowed, and then also applies to **mobile data** |
| Future | marked deprecated from iOS 27 in favour of a declarative configuration, `com.apple.configuration.network.dns-settings`. Test new profiles on iOS 27 **(verify)** |

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>PayloadType</key><string>Configuration</string>
  <key>PayloadVersion</key><integer>1</integer>
  <key>PayloadIdentifier</key><string>com.example.dns.profile</string>
  <key>PayloadUUID</key><string>11111111-2222-4333-8444-555555555555</string>
  <key>PayloadDisplayName</key><string>Example DNS</string>
  <key>PayloadContent</key><array><dict>
    <key>PayloadType</key><string>com.apple.dnsSettings.managed</string>
    <key>PayloadVersion</key><integer>1</integer>
    <key>PayloadIdentifier</key><string>com.example.dns.profile.doh</string>
    <key>PayloadUUID</key><string>66666666-7777-4888-9999-aaaaaaaaaaaa</string>
    <key>PayloadDisplayName</key><string>Example DNS over HTTPS</string>
    <key>DNSSettings</key><dict>
      <key>DNSProtocol</key><string>HTTPS</string>
      <key>ServerURL</key><string>https://dns.example.com/dns-query/CREDENTIAL</string>
      <key>ServerAddresses</key><array><string>203.0.113.54</string></array>
    </dict>
  </dict></array>
</dict></plist>
```

```bash
plutil -lint dns.mobileconfig                    # macOS; new UUIDs: uuidgen
openssl smime -sign -signer cert.pem -inkey key.pem -certfile chain.pem -nodetach -outform der \
  -in dns.mobileconfig -out dns-signed.mobileconfig     # unsigned profiles show a red "Not Verified"
```

- Serve it as `application/x-apple-aspen-config` over HTTPS and ask the customer to open it in **Safari**. Browsers inside
  messengers do not install it. Then Settings, General, VPN and Device Management, Install.
- Safari has no login of your app. Use a one-time download link that ends after a few minutes.
- Removing it or choosing another resolver is done by the customer in Settings. If the server dies and failover is off,
  **the whole phone seems offline**. Send the "how to turn it off" text together with the profile.
- A list change in `SupplementalMatchDomains` needs a new profile on every phone. Keep the list on the server if you can.
- **An active VPN usually brings its own DNS.** The profile then has no effect until the VPN is off. The same is true for
  Private DNS with many Android VPN apps **(verify)**. Do not sell "DNS plus VPN at the same time" without a test on
  both systems.

## 11. Customers whose address changes

Mobile and many home lines change address several times a day. The registered address is then wrong and, worse, belongs
to a stranger.

| Method | Works for | Weakness |
|---|---|---|
| Button "register this address" in a bot or site | home lines | breaks after each change; with a VPN on, it registers the VPN's address |
| Dynamic DNS name in the router, looked up every minute | home lines with a router client | delay |
| DoH credential seen, then this source address is opened on the proxy for some hours | phones | needs the log or tag from dnsdist to the firewall set |
| Whole /24 or /16 of an operator | nobody | opens the service to strangers, **do not** |

Recommended: DoH or DoT with a credential for the lookup, and the proxy opens for the address that used the credential,
with a timeout (6 to 12 h) and at most two addresses per credential. A new address pushes the oldest one out.

- **Encrypted DNS alone does not solve a changing address.** The lookup works from anywhere, but the game's TLS
  connection still meets the proxy's address list. Symptom: names resolve to the proxy, pages do not load.
- Carrier NAT: one address can be hundreds of people. Opening it lets neighbours use the service. Accept it knowingly,
  with a short timeout, and do not count usage by address.
- Register IPv4 **and** block or handle IPv6, or the phone uses the other family.
- The registration page must open from inside the country without a VPN. Put it on a name that is not filtered, and
  check it daily. If it is down, all changing customers are down.
- Show the registered address and the current one side by side. That answers most support questions.

## 12. Which names to proxy, and which never

- **Never proxy a name you have not captured.** Record a complete attempt on the device: start, login, store, match. Take
  names from the resolver log of that one address.
- Names used over UDP, on their own ports, or without SNI must get the **real** answer. Proxying them breaks the match
  although login works. Voice, matchmaking and anti-cheat are typical.
- Test each name 8 to 10 times from both sides: directly from the country, and from the exit. Many refused names are
  refused at the exit too, because the exit is a datacenter address. Those do not get better with DNS.
- Rewrite A, and answer AAAA and HTTPS (type 65) with no data for the same names. Otherwise the app uses IPv6 or HTTP/3
  and goes around the proxy.
- Response policy zones and DNSSEC: a rewritten answer in a signed zone fails on clients that validate. Wildcards
  (`*.example.com`) do not cover the name `example.com` itself: add both.
- A wrong time zone or store country on the device looks exactly like a regional block. Ask before changing lists.
- Keep one list, versioned, and compare it on all exits. One exit was found 15 rules behind the
  other: the same game then works on some attempts only.

```bash
for h in exit-de exit-nl; do printf '%s ' "$h"; ssh "$h" 'sha256sum /etc/smartdns/rules.txt' </dev/null; done
```

## 13. Capacity, failover, monitoring

DNS itself is cheap. The proxied traffic, conntrack and nginx limits are what end first.

| Limit | Default | Use | Note |
|---|---|---|---|
| nginx `worker_connections` | 512 in the source, 768 in Debian packages | 8192 | counts **both** sides: one customer session uses two (**verified**) |
| `worker_rlimit_nofile` | inherits the service limit | 65536 | at least twice `worker_connections` |
| `nf_conntrack_max` | often 65536 on small hosts | 262144 | resets after a reboot without the module load: [capacity.md](capacity.md) section 7 |

`operator-observed` load test: 20,000 idle proxied connections took about 17 KB of memory each and 9 to 18 percent of a
small CPU. With the default, two workers are full at about 750 proxied sessions. Put stop limits in any load test
(conntrack 45 percent, CPU 70 percent) and run it off-peak.

```bash
sysctl net.netfilter.nf_conntrack_count net.netfilter.nf_conntrack_max
ss -s; nginx -T 2>/dev/null | grep -E 'worker_(connections|rlimit|processes)'
journalctl -u nginx --since -1h | grep -c 'worker_connections are not enough'
```

Failover and parity:

- Two entries at least, on different providers. Most devices keep using the first DNS address for seconds before they try
  the second, so a dead first entry feels like a slow internet.
- Each entry must offer the same set: 53, DoT, DoH, 80 and 443 proxy, registration, usage reports. Failover to an entry
  without DoT cuts every Android customer.
- **Order the backends by path quality.** `operator-observed`: direct TLS connections from an in-country entry to the
  exit were cut after 8 to 10 answers, and about 75 percent of fresh lookups failed. The same exit through the tunnel
  answered 20 of 20. The cache hid it. More memory and CPU changed nothing. Fix: tunnel first (`order=1`).
- dnsdist's health check sends one small query. A path that dies after ten answers stays "up". Monitor with 20 fresh names
  per minute from each entry.
- Do not put a heavy VPN relay on the same small server. Games feel CPU steal long before downloads do.

| Watch | Alert |
|---|---|
| 20 fresh names per entry, per protocol, from inside the country | fewer than 19 answers, twice |
| a real TLS request through the proxy for three names | any failure, twice |
| conntrack use, nginx connection use | 60 percent |
| age of the customer list and the rule list on each node | older than 15 minutes |
| certificate end date as seen from outside | 14 days |
| usage or log messages from each node | **silence** for 10 minutes is an alert too |

What logs show: the entry sees the customer's address. An exit behind a tunnel sees only the tunnel address, and DoT or
DoH forwarded as raw TCP is invisible at the entry. Count usage at the entry. Query logs are private data: keep hours or
days, not months, and never sell or share them.

## 14. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Works on Wi-Fi, not on mobile data | another address, or the profile is missing | registered against current address | DoH credential, section 11 |
| Names resolve to the proxy, pages do not open | address not in the proxy set | `nft list set inet smartdns allowed` | add it; look for a second address family |
| Works once, then not for hours | address changed | same | timeout set by credential |
| Known games fine, new one fails | name not listed | resolver log during one attempt | section 12 |
| Login fine, match never starts | UDP name proxied, or game traffic needs a VPN | answer for the match server's name | real answer for it, or sell WireGuard |
| Every second attempt fails | rule lists differ, or one dead backend | `sha256sum`, `showServers()` | same list; order by path |
| Only new sites are slow | fresh lookups fail, cache hides it | 20 fresh names | tunnel path first |
| Phone "has no internet" after the profile | DoH server unreachable, failover off | turn the DNS off in Settings | repair the server; send the instructions |
| Profile does not install | opened inside a messenger | open in Safari | one-time link |
| Android "Private DNS server cannot be accessed" | port 853 filtered, wrong name or expired certificate | `openssl s_client -connect NAME:853` | certificate; offer DoH through an app |
| No effect while the VPN is on | VPN brings its own DNS | turn it off | put the rules on the VPN's resolver |
| Outgoing traffic high, strange addresses on port 53 | open resolver | section 8 test | close the ACL |
| nginx refuses to start after a list change | long name | `nginx -t` mentions `map_hash_bucket_size` | 128 |
| Proxy at 100 percent CPU, connections to itself | proxy uses the rewriting recursor | `resolver` line | clean recursor, section 7 |
| Ping good, game jumps | jitter or loss | `irtt` for 3 minutes | other path; check under load |
| WireGuard: handshake, then nothing | UDP cut after the first packets, or MTU | `wg show`, MTU loop | other port or relay over TCP; 1280 |

## 15. What to tell customers

| Customer asks | Honest answer |
|---|---|
| "Will my ping go down?" | Sometimes. A tunnel helps only when your provider's route is bad. It cannot beat distance. Try it for a day first. |
| "DNS for lower ping?" | DNS opens stores and logins. It does not change the ping in a match. |
| "Is it hidden?" | Smart DNS does not hide or encrypt your traffic. We see which names you look up. A VPN hides it from your provider, not from us. |
| "Can I be banned?" | The game's rules decide. Some forbid region changes or VPNs. We cannot promise anything here. |
| "One account for the family?" | One key or credential per device. With one file on two phones both drop. |
| "It worked yesterday" | Please send: game, operator, Wi-Fi or mobile, time, and the address from our check page. |

Sell with a trial. Name the games and operators that were tested and the date. Do not publish a single ping number: give
a range, the operator and the hour.

## 16. Sources

Read on 2026-12-16. Trust label: official, unless noted.

| Source | Used for |
|---|---|
| [dnsdist documentation](https://www.dnsdist.org/), read in the [PowerDNS repository](https://github.com/PowerDNS/pdns) under `pdns/dnsdistdist/docs` | ACL, rules, dynamic blocks, DoT, DoH, server policies, cache, `--check-config` |
| [Apple device-management schema](https://github.com/apple/device-management), `mdm/profiles/com.apple.dnsSettings.managed.yaml` | iOS profile keys, versions, limits |
| [Android Developers Blog, DNS over TLS](https://android-developers.googleblog.com/2018/04/dns-over-tls-support-in-android-p.html) | Private DNS takes a host name |
| [Microsoft DoH client](https://learn.microsoft.com/en-us/windows-server/networking/dns/doh-client-support) | Windows cmdlet |
| [nginx ssl_preread](https://nginx.org/en/docs/stream/ngx_stream_ssl_preread_module.html), [nginx core](https://nginx.org/en/docs/ngx_core_module.html) | SNI proxy, connection limits |
| [CISA TA14-017A](https://www.cisa.gov/news-events/alerts/2014/01/17/udp-based-amplification-attacks), [RFC 5358](https://www.rfc-editor.org/rfc/rfc5358), [RFC 8482](https://www.rfc-editor.org/rfc/rfc8482) | amplification, closed recursion, ANY |
| [wireguard-tools](https://github.com/WireGuard/wireguard-tools) `wg.8` | keepalive |
| [irtt](https://github.com/heistp/irtt), [iperf3](https://github.com/esnet/iperf), [mtr](https://github.com/traviscross/mtr): all pushed to in the second half of 2026 | measuring |

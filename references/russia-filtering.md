# Filtering in Russia: patterns, checks, and what to run

Checked 2026-12-16 from public sources in Russian and English. Nobody publishes how the filter is configured. Rules change within days and differ by operator, city, network segment and foreign subnet. Treat every row as a hypothesis to test, not as a fact about today.

Evidence labels used below:

| Label | Meaning |
|---|---|
| **measured** | a published test with a method, often from few points |
| **many reports** | several independent users or services saw it |
| **single report** | one person, one server |
| **(verify)** | not confirmed by us, test before you act on it |

## Contents
1. First five minutes
2. Signature table
3. How the filter works now
4. Protocols: what dies first
5. Differences between operators
6. Mobile whitelists and shutdowns
7. Diagnostic procedure
8. What to choose today
9. Entry servers inside Russia
10. Cloudflare and other CDNs
11. Apps, stores and payment
12. Law: facts an operator must know
13. Measurement pitfalls
14. Sources

## 1. First five minutes

"The server is blocked in Russia" is at least five different faults. The fix for one does nothing for the others.

| Question | Test | If yes |
|---|---|---|
| Is the server down for everybody? | connect from abroad, provider console | repair the server, not censorship |
| Does TCP open from two Russian networks? | section 7, step 2 | No on both: address ban. No on one: operator or whitelist |
| Does a small reply arrive but a 1 MB file stop near 16 to 25 KB? | step 3 | the freeze |
| Does another SNI to the same address pass? | step 4 | name or fingerprint rule |
| Do Yandex, VK and Gosuslugi open and nothing else, on mobile data only? | ask the customer | mobile whitelist, section 6 |

Do not change protocol, port and address at once. You will not know what helped, and a second address can be lost the same day.

## 2. Signature table

| Symptom | Likely cause | Check | What to do |
|---|---|---|---|
| TCP connects, the page starts, then hangs with no RST after about 16 to 25 KB (about 25 packets, about 8 on some mobile segments) | **The freeze**: limit per connection toward listed foreign subnets | download 1 MB of random data three times; 30 small requests pass | move to a subnet that passes from your customers' networks, or put a Russian entry in front |
| Health check is green, `generate_204` is the fastest of all, users have no internet | the same freeze: a small reply never reaches the limit | probe with a 100 KB incompressible file | change the probe, section 7 step 3 |
| TCP, UDP and SSH from every Russian network time out. From abroad all is fine | **address ban** on the TSPU | step 2 from two operators and one data centre | new address. Separate entry and exit addresses. Protocol and port changes do not help |
| Same as above but ping answers | address ban too. ICMP is treated differently in different reports | never decide by ping | same |
| All neighbours in the /24 are dead as well | subnet ban, or the provider is down | test two neighbour addresses and the provider status page | another provider or ASN |
| TLS stalls after Client Hello with one SNI, passes with your own domain | **SNI rule** for that foreign subnet | step 4, same address, two names | use your own domain as SNI on a site you really serve |
| Works with `fp=firefox`, fails with `fp=chrome` on the same server | fingerprint rule | change only the fingerprint | keep the one that passes for this operator |
| Works for a minute, then all new connections fail for 1 to 10 minutes | **parallel handshake rule**: several TLS handshakes to one name in a short time | close every client, wait 10 minutes, open one connection | one multiplexed connection, no retry storms, fewer health checks |
| SSH, SIP or Hysteria works, TLS proxies on the same address do not | TLS rule, not an address ban | step 2 for port 22 and UDP | different transport on the same address, for a while |
| WireGuard or OpenVPN handshake never completes, AmneziaWG does | protocol signature in the first packets | compare on the same server and port range | AmneziaWG with your own random values, or a TCP method |
| AmneziaWG stops for everyone in 5 to 15 minute steps | temporary rule or address ban in progress | check whether SSH stops at the same time | test a second address before you touch the parameters |
| HTTP/3 to some names fails, HTTP/2 works | QUIC SNI filter (QUIC v1, any UDP port) | block UDP 443 on one client | let clients fall back to TCP |
| Dead on MegaFon mobile, alive on MTS and at home | whitelist mode or operator rule | a neutral foreign site on the same SIM | section 6 |
| Dies on one carrier right after many reconnects with different names | reported SNI brute force penalty (Beeline mobile, single thread) | wait, then one clean attempt | stop automatic SNI scanning |
| Site opens, bank or marketplace app says "turn off VPN" | the app detects the VPN | section 11 | split routing, or VPN off for that app |
| Names resolve to strange addresses over UDP 53 | DNS interception (reported August 2026, UDP only) | compare `dig` with `dig +tcp` | DNS inside the tunnel |

## 3. How the filter works now

TSPU boxes stand in the networks of operators and are managed centrally by Roskomnadzor. The provider that sold you a server cannot change them. Selectel says the same in its documentation (updated 2026-11-12).

### 3.1 The freeze after 16 to 25 KB

| | |
|---|---|
| Since | June 2025. Cloudflare published its own measurement on 2025-06-26: only about the first 16 KB of a response arrive, on HTTP/1.1, 2 and 3 (**measured**) |
| What counts | probably packets, not bytes. Tests on 2026-11-05 and 06: about 25 packets on home lines, 4.8 KB with small packets and 33 KB with full ones; about 8 packets on Beeline and MTS mobile (**measured**, one person, one city, 435 files in 206 networks) |
| Where | chosen foreign networks. In that test: OVH 12 of 12 and GTHost 11 of 11 points stalled, all 36 Cloudflare points passed, 87% of all points were fine at home |
| Not everywhere | 15 reader measurements by 2026-11-25 differed. Red Atlas on 2026-11-28: 65 of 689 foreign addresses on one MTS mobile segment, not on other MTS segments |
| Exempt | short connections, some names, sometimes SSH |

Consequences:
- A server can be "online" in the panel, win every ping test, and be useless. This is the most common wrong diagnosis.
- `url-test` groups rank frozen servers first, because an unloaded dead server answers quickly.
- A Russian data centre can freeze too. Test the exact pair of networks.

### 3.2 Address and subnet bans

Waves were reported on 4 August, 21 September, 5 November and 16 to 21 November 2026 (**many reports**). A study of 1.3 million chat messages of administrators (2026-12-02, the author gives 10 to 20% error) describes addresses that died 1 to 3 minutes after the first use in November. The same collection has servers that live for months.

| Question | What the sources say |
|---|---|
| What is dropped | packets **from Russia to** the address. One two-sided test (2026-11-09) saw packets from the banned server still arriving in Russia while the replies were lost. A forum tester on 15 and 16 December saw replies pass. Contradiction, unresolved |
| How long | from 5 hours to 2 months, single cases up to 6 months. Nobody has statistics. Do not promise a date |
| Share of addresses | Amnezia: 0.7% in its own cloud against 7.8% at other providers (autumn 2026, its own numbers). Scan of 6.3 million addresses on 2026-12-06: Hetzner 0.8%, DigitalOcean 0.6%, OVH 1.1%, Vultr 0.2%, small VPS brands 10 to 12% |
| Single address or subnet | mostly single. Only 17 whole subnets in that scan |
| Comes back | 29.4% of 2,819 dead addresses answered again after two days (same study) |

**Why an address is banned is not proven.** Versions with at least some support:

| Version | For | Against |
|---|---|---|
| Russian apps on the customer's phone report the address they see, which is the **exit** | Amnezia and other services say it; exit-only addresses without any inbound were banned in 25 hours to 2 days (**single reports**) | no published link between an app and a ban |
| Volume or number of connections from Russia | banned after 130 GB in 8 days; a legitimate project with about 70 WebSocket connections a day was banned too | many busy servers live |
| Active probing | scanners from state ranges visible before some drops | scanners reach everybody |
| Subscription leaks: the list of all servers is public | Amnezia found that old clients exposed servers; addresses taken out of subscriptions recovered in 4 to 5 days in one report | |

The measures that follow from these are cheap, so take them without waiting for proof: section 8.

### 3.3 TLS rules on 443

- **Parallel handshakes** (reported from June 2026, called the "Siberian" rule): a foreign subnet on the list, plus a suspicious TLS fingerprint, plus more than 3 parallel handshakes to one name within 60 seconds. The connection freezes for about 120 seconds, and a fingerprint change during the freeze extends it to about 600. Thresholds come from one author. Red Atlas could neither confirm nor reject them on 2026-12-08.
- **Name lists per foreign subnet.** On 2026-12-08 the same Hetzner and DigitalOcean servers were asked for 65 names. 38 stalled, among them google.com, microsoft.com, apple.com, github.com, yandex.ru, gosuslugi.ru. 24 passed, among them no SNI at all, example.com and an invented own domain. Contabo passed all of them (**measured**, data centre points of one provider).
- The lesson: a famous foreign brand as REALITY SNI on a Hetzner address is now a bad choice. Use your own domain.
- **Fingerprint.** Several guides say `chrome` is flagged more often than `firefox` or `edge`. Xray guarantees REALITY only for `chrome`, `firefox` and `safari`, so test `firefox` first.
- Trade-off of a self-hosted site ("self-steal"): the name points at the same address, so the pair is consistent, but a wave on 4 August also hit self-steal servers.

### 3.4 QUIC, ECH and DNS

- QUIC: SNI-based filtering on every UDP port, QUIC v1 only, 420 seconds of residual blocking on the same 4-tuple, only for traffic that leaves Russia (**measured**, FOCI 2026 paper).
- ECH to Cloudflare with the outer name `cloudflare-ech.com` has been blocked since November 2024.
- Plain DNS is intercepted on some networks, and public DoH addresses (Google, Cloudflare, Quad9) are reported blocked on others.

## 4. Protocols: what dies first

| Protocol, direct from Russia to abroad | State at the end of 2026 | Level |
|---|---|---|
| OpenVPN UDP and TCP, plain WireGuard | recognised from the first packets since August 2023. Do not sell | many reports |
| L2TP, PPTP, IPsec, IKEv2 | listed as detected in reviews. No dated public IKEv2 measurement found **(verify)** | single source |
| Shadowsocks, including 2022 | fully random first packet is recognised; dead on one Beeline region since early 2024, others vary | single reports |
| MTProto FakeTLS proxies | mostly failing since late May 2026. Newer servers try to keep up | many reports |
| VLESS + REALITY + Vision on 443 | works on many lines, hit in waves on 2025-11-22, 2026-02-17, May and June 2026 | measured by services |
| VLESS + REALITY + XHTTP | fewer connections, a little better in one data set | measured by one app |
| VLESS without TLS | do not use across the border, content is readable | |
| AmneziaWG 1.x with default values | values learned, weak | many reports |
| AmneziaWG 2.0 and 3.x with own values | works often. Useless on a mobile whitelist or a banned address | many reports |
| Hysteria 2, TUIC | depends on the operator: dead on T2 mobile in reports from October 2025 to May 2026, mixed on Beeline and MegaFon | many reports |
| WebSocket or XHTTP behind a CDN | survived the 16 June wave in one test stand. The CDN ranges have their own trouble, section 10 | single report |
| Snowflake | DTLS filter since 2026-03-30 | measured |

Numbers from real use, one client app (HopFox), share of successful attempts, 30 October to 5 November 2026: XHTTP 74% of 2,464, REALITY 66% of 2,014. A week earlier: REALITY 59%, XHTTP 71%, AmneziaWG 63%. From Germany the same app got REALITY 76% and XHTTP 66%, so a third of the failures has nothing to do with Russia.

## 5. Differences between operators

Snapshots, not properties. One operator has several segments with different rules.

| Operator | Reports | Date |
|---|---|---|
| MTS, MGTS | 8-packet freeze on mobile; addresses blocked within minutes; 35 of 75 test servers failed on one day | Nov 2026 |
| Beeline | 8-packet freeze on mobile; most REALITY servers dead on 24 and 25 October while other operators worked; penalty after SNI brute force | Oct and Nov 2026 |
| MegaFon, Yota (runs on the MegaFon radio network) | hardest whitelist: no packet to addresses outside the list in the south in August; 27 of 75 test servers failed | Aug to Nov 2026 |
| T2 | QUIC protocols dead in many reports; an entry that works on MTS can be silent here | to May 2026, Nov 2026 |
| Virtual operators of banks (T-Mobile, SberMobile) | second segment of a large Client Hello lost | 10 Nov 2026, one thread |
| Rostelecom | 0 of 75 failures on 28 November in the same monitoring; SSH throttling reported since 11 August | 2026 |
| Dom.ru (ER-Telecom) | address bans with empty traces after the second hop; TLS to Hetzner killed in Tatarstan on 15 November | Nov 2026 |

Always store with a ticket: operator, home or mobile, region, time, server address, app. Ask for nothing else.

## 6. Mobile whitelists and shutdowns

**What it is.** During a "security" restriction a mobile operator passes only listed destinations. Layer one is an address list, layer two a name list. On 2026-04-25 one study counted 63,126 addresses, 0.14% of Russian IPv4, with 20 to 30% error. Only TCP 80, 443 and 22 passed there, and nearly all UDP was cut.

**Official position** (Ministry of Digital Development, 2026-03-21): mobile only, home lines are not affected. More than 500 services on 2026-04-23, about 900 permitted resources in November. Scattered reports of home lines in whitelist mode exist for April and May 2026. Some of those providers used LTE behind the scenes.

**Other modes.** Complete loss of mobile data, for hours or weeks (Moscow, March 2026). Roaming SIMs are filtered too since the end of June 2026, confirmed by the ministry. A foreign SIM has also had a 24 hour "cooling" period since 2025-10-06.

**Does a Russian cloud address pass?** Red Atlas, 2026-12-10, 35 modems:

| Destination | Reachable from |
|---|---|
| Yandex main page and cloud console | 34 of 35 |
| A customer VM in Yandex Cloud | **4 of 35** |
| Yandex API gateway and functions | 2 of 35 |
| Selectel CDN | 35 |
| VK Cloud storage | 34 |
| Telegram | 0 |

A whitelisted SNI to a foreign server did not help in that test, and public lists were unreliable. Conclusions for an operator:

- Renting a "white IP" is a business with a short life. Hosters take such addresses back, block accounts and ask for identity documents (reported January to November 2026). 953 complaints about server deals were counted between August and October.
- Abusing a CDN or cloud front that belongs to someone else breaks its terms and can cut off real users. This skill does not describe it.
- Say honestly to customers that no plan covers whitelist hours. Offer Wi-Fi, and keep a status page on a Russian resource.
- The state list: the ministry asked hosters in September and October 2026 to put permitted services into separate subnets. Expect fewer neighbours on permitted ranges in 2027.

Universal lists such as [hxehex/russia-mobile-internet-whitelist](https://github.com/hxehex/russia-mobile-internet-whitelist) (MIT, last push 2026-07-24) show what passed somewhere, not what passes on one SIM now.

## 7. Diagnostic procedure

### Vantage points

| Point | Use | Limit |
|---|---|---|
| A customer or friend on the real network | the only proof for that network | VPN must be off. Ask for one command or one web check |
| Your own SIM or a USB modem on a small computer in Russia | mobile truth | one region, one segment |
| Rented VPS in Russia, contract in your own name | repeatable tests, also the entry server | data centre paths are filtered less than homes in one comparison (91.6% agreement, the misses were mostly homes). Some hosters filter SSH or YouTube themselves |
| Web checkers: [cheburcheck](https://cheburcheck.ru), [hyperion-cs checkers](https://hyperion-cs.github.io/dpi-checkers/ru/tcp-16-20) | quick look from scanners, or from the customer's own browser | strong signal, not proof. cheburcheck passed Hetzner addresses that were frozen |
| Globalping, check-host.net, ping-admin | ping and TCP from data centres | check-host.net itself was reported blocked by address in Russia on 2026-11-21 |
| OONI Explorer | history, per network | sites, not your server |

**Testing legally from a rented Russian VPS.** Hosters must be in the state register and identify clients, so rent under real data and read the acceptable use rules. Test only addresses you own or public test files that a hoster publishes for speed tests. Do not scan ranges: it is against the rules of most hosters, and scans are also how measurement goes wrong.

### Step 1: from abroad

```bash
curl -sk -m 8 -o /dev/null -w '%{http_code} %{time_connect}\n' --resolve www.example.com:443:203.0.113.10 https://www.example.com/
ssh -o ConnectTimeout=8 -o BatchMode=yes root@203.0.113.10 true; echo "ssh exit $?"
```

If this fails, stop. It is your server or its provider.

### Step 2: layer by layer from Russia, two networks

```bash
H=203.0.113.10; N=www.example.com          # your server, your own domain on it
for p in 22 80 443; do timeout 6 bash -c "exec 3<>/dev/tcp/$H/$p" 2>/dev/null && echo "tcp $p open" || echo "tcp $p closed"; done
curl -sk -m 10 -o /dev/null -w 'tls %{http_code} connect %{time_connect} tls %{time_appconnect}\n' --resolve $N:443:$H https://$N/
sudo mtr -rwzc 20 -T -P 443 $H
```

| Result | Meaning |
|---|---|
| every port closed on both networks, open from abroad | address ban |
| closed on one network only | operator rule or whitelist |
| ports open, TLS `000` | name, fingerprint or handshake rule: step 4 |
| TLS fine | step 3 |

### Step 3: the freeze

On the server, in its own directory and for a few minutes. Impact: an extra open port. Stop it after the test.

```bash
mkdir -p /root/fz && cd /root/fz && head -c 1048576 /dev/urandom > 1m.bin && head -c 1000 /dev/urandom > 1k.bin
timeout 900 python3 -m http.server 8080 --directory /root/fz
```

From Russia, then from abroad as a control:

```bash
for i in 1 2 3; do curl -s -m 30 -o /dev/null -w '%{http_code} %{size_download} bytes %{time_total}s\n' http://203.0.113.10:8080/1m.bin; done
for i in $(seq 30); do curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://203.0.113.10:8080/1k.bin; done | sort | uniq -c
```

Read `size_download`, not the code: a frozen download can still print `200`. Frozen: size stops between about 14,000 and 34,000 bytes with a timeout, three times out of three, while abroad the full 1,048,576 arrive. Repeat through the real protocol with a client. A plain HTTP test proves the path, not your proxy.

For monitoring, probe a **100 KB random file** through each server, not `generate_204`. Random matters: compressible text can fit under the limit.

Ready tools, read before running: [MarkSinD/freeze-check](https://github.com/MarkSinD/freeze-check) (MIT, bash and curl, 435 points, keeps results local), [hyperion-cs/dpi-checkers](https://github.com/hyperion-cs/dpi-checkers) (Apache-2.0, `dpi-ch` v0.15.0 of 2026-12-01), [Runnin4ik/dpi-detector](https://github.com/Runnin4ik/dpi-detector) (MIT, v4.2.4; its white SNI results were disputed on the forum in August 2026).

### Step 4: name against address

```bash
H=203.0.113.10
for n in www.example.com www.google.com www.microsoft.com; do
  printf '%s ' "$n"; timeout 8 openssl s_client -connect $H:443 -servername "$n" -tls1_3 </dev/null 2>/dev/null | grep -c 'BEGIN CERTIFICATE'
done
```

Run it from abroad as well. `1` means the handshake came back. Own name 1 and a famous name 0 only from Russia: a name rule on that subnet. Wait a minute between rounds. A tight loop can trigger the parallel handshake rule and spoil the result.

### Step 5: look at the server

```bash
timeout 60 tcpdump -ni any "host 192.0.2.50 and port 443" -c 60      # 192.0.2.50 = the tester's public address
```

| On the server | Meaning |
|---|---|
| no SYN arrives | dropped on the way in: address ban or whitelist |
| SYN, SYN-ACK, then SYN again | your reply or the next packet is lost |
| data out, no ACK after the same amount each time | the freeze |
| Client Hello never arrives complete | large Client Hello lost, try another fingerprint |

### Step 6: ask the provider

Selectel's own procedure: diagnose in both directions, open a ticket with the address pair and traces, keep the test traffic running for 7 days so that the operator can look, or take a new address. The hoster cannot lift the rule.

## 8. What to choose today

| Customers are on | First choice | Second | Keep in reserve |
|---|---|---|---|
| Home lines, a foreign server that passes the 1 MB test | VLESS + REALITY with your own domain, one multiplexed XHTTP connection | AmneziaWG with own values on **another** address | Russian entry |
| Mobile, no whitelist | Russian entry on two different hosters, Xray inbound | AmneziaWG entry | another operator's SIM |
| Mobile in whitelist hours | nothing dependable | Wi-Fi | honest notice |
| Banks, state sites, marketplaces | not through the tunnel at all | split routing on entry and client | |

Rules that cost little:

1. **Two addresses per exit role.** Clients connect to one, traffic to the internet leaves from another (second address, second server or WARP). Reported to help by several operators, with at least one counter-example where both were banned.
2. **Never send Russian sites through the foreign exit.** Route them direct on the client and on the entry. It also removes the traffic that shows your exit address to Russian services.
3. **One protocol family per address.** A ban on the address takes AmneziaWG and VLESS together.
4. **Multiplex.** XHTTP with its connection reuse. Never `mux` together with Vision.
5. **Own domain as SNI**, with a real page. No famous brand.
6. **Servers are not all in one subscription.** Give each customer two or three, keep spares unpublished.
7. **Block torrents** at the entry. One tester lost the address with in = out in a day, and kept it with separate addresses.
8. **Spread providers and ASNs.** Share of provider IPv4 on block lists in October 2026: Hetzner 11.9%, Contabo 13.2%, OVH 13.5%, DigitalOcean 22.8%, Aeza 24.9%. Two small ones were under 1%. Small is not safe either: see 3.2.
9. **IPv6 is rarely banned** in reports, so an IPv6 leg from entry to exit is a cheap reserve.

When an address dies: remove it from the subscription, move users, stop all traffic to it, and test it again after 3, 7 and 14 days. Full flow: [My IP got blocked](../guides/direct/README.md#my-ip-got-blocked-flow).

## 9. Entry servers inside Russia

Runbook with configs: [russia-entry-relays.md](../guides/tunnels/russia-entry-relays.md).

| It helps with | It does not help with |
|---|---|
| the freeze between homes and foreign hosting | mobile whitelists, unless that address is on the operator's list |
| foreign exit never seen by customers' phones | the crossing from the entry to the exit, which also passes a TSPU (installation at data centres was reported in 2026) |
| Russian sites leaving from a Russian address | bans of the entry: one lived 3 days, then only port 443 was blocked (28 November) |
| changing exits without touching clients | the law: a Russian hoster sees your identity and gets the requests |

**Risks to tell the owner before buying.**
- Since 2026-06-26 hosters may not give capacity to owners of circumvention tools that do not obey the state system (section 12). Accounts are closed without a refund in user reports.
- The hoster must be in the state register and must identify you.
- All customers of the entry are visible there by address. Do not log more than you need, and do not keep panel databases on it.
- "Russian data centre" is not one thing. Two entries need two hosters and two ASNs. One location with a single entry is one ticket away from an outage.

## 10. Cloudflare and other CDNs

| Date | Event | Level |
|---|---|---|
| since 2025-06-09 | the 16 KB limit on Cloudflare sites from several Russian operators | measured by Cloudflare |
| 2026-08-28 and 09-02 | reachability depends on the prefix; a small list of names passes; a `chrome` fingerprint failed where `firefox` passed | single thread |
| 2026-11-05 and 06 | 36 of 36 Cloudflare points pass on one home line | measured |
| 2026-11-17 and 18 | several ranges blocked on TCP whatever the name, partly rolled back within a day, remains until 22 November | many reports |
| December 2026 | collateral blocks of parts of Google, Fastly (pypi), Wikipedia for a day | many reports |

So a CDN hides the origin address but is no safe harbour. Test each prefix with the 1 MB file, do not trust a "clean IP" list from last week, and read [cloudflare.md](cloudflare.md) for its rules. Do not depend on a package mirror or a GitHub download from a Russian server during an incident: keep the files on your own host.

## 11. Apps, stores and payment

**VPN detection.** The ministry sent a detection method to platforms on 2026-04-06 and asked them to limit VPN users by 15 April. Ozon and Wildberries let VPN users in again on 28 April but still detect them. A test of 30 Android apps found a VPN check in all of them; 13 read the list of network interfaces, and 7 can list installed VPN apps. Split tunnelling therefore does not always hide the VPN. Options that remain: VPN off, work profile, router with split routing, or a second device.

**Stores.** Apple removed more than 20 VPN apps from the Russian store at the end of March 2026, among them Streisand, V2Box, v2RayTun and Happ. One Happ version was removed again on 24 June and returned under a new name about 5 days later. Installed copies work but get no updates. Google Play had removed only 6 of 212 demanded apps by August 2026 (GreatFire). 

Our own check with the Apple lookup API on 2026-12-16 (**measured**):

| Russian App Store | Apps |
|---|---|
| present | AmneziaWG, DefaultVPN (seller is an Amnezia company), Karing, Clash Mi, OneXray, Shadowrocket (paid), WireGuard, OpenVPN Connect |
| missing, present in the US and Kazakhstan stores | Happ - Proxy Utility (Flyfrog LLC), Streisand, V2Box, Hiddify, AmneziaVPN, INCY |
| copies with similar names from unrelated sellers | several "Happ", "Streisand" and "v2raytun" lookalikes appear in search. Never recommend an app by name only, send the link |

More: [clients](../guides/clients/README.md#store-availability).

**Payment.** The four large mobile operators stopped Apple account top-up from phone balance on 2026-04-01. A cap on foreign mobile traffic (50 GB a month is the figure in the press of 2026-12-14) is a draft and not adopted.

**Replies for customers:** [support-playbook-ru.md](../guides/clients/support-playbook-ru.md).

## 12. Law: facts an operator must know

This is not legal advice. It is a list of points to take to a lawyer, with the state on 2026-12-16. Read the current text on the official portal before you decide anything.

| Topic | What sources say | Not settled |
|---|---|---|
| Using a VPN | no article punishes the use itself. Since 2025-09-01 KoAP 13.53 fines a **deliberate search for extremist material**, also through a VPN, with 3,000 to 5,000 roubles | use of a circumvention tool as an aggravating circumstance in a crime: check the exact act **(verify)** |
| Advertising | advertising a circumvention tool is prohibited (Law on Advertising, article 5 part 10.8). KoAP 14.3 part 18: citizens 50,000 to 80,000, officials 80,000 to 150,000, companies 200,000 to 500,000 roubles. A first known decision fined a link in a Telegram channel | which sentence counts as advertising is decided case by case |
| "Popularising" | Roskomnadzor order 168 of 2023-11-08, in force 2024-03-01: information that describes ways to bypass blocks, encourages, justifies or offers access can be blocked | an exemption for scientific text is often quoted, not confirmed here **(verify)** |
| Owner of a VPN service | article 15.8 of law 149-FZ: connect to the state system and block listed resources, with short deadlines | |
| Hosting | since 2026-06-26 (article 10.2-1 of 149-FZ as quoted by a legal database) hosters may not provide capacity to owners who do not comply | number of the amending law not found **(verify)** |
| Hosters | must be in a register since 2024-02-01 and identify clients. A draft of 2026-09-30 adds a list of such clients and a one-year ban, planned for 2028 | draft, not law |
| Plans | Roskomnadzor's target is blocking 92% of VPN services by 2030. 469 services were restricted by 2026-02-26 | |

Working rules for agents and support staff:
- Do not write adverts, referral texts or public "how to bypass" posts for a Russian audience. Pass the question to the owner.
- Support replies stay in a private chat, describe the customer's paid service, and never promise access to prohibited resources.
- Do not tell a customer that something is legal or illegal. Say that you cannot advise on law.
- Do not give customer data to anyone who writes "from the police" in a chat. Pass it to the owner at once.

## 13. Measurement pitfalls

- **VPN left on.** The test then measures the exit. First check which address `curl -4 https://ifconfig.co` shows.
- **Ping.** With an address ban it passes in some reports and fails in others.
- **Small replies.** `204`, a login page and a TCP connect all pass a frozen path.
- **A speed test site.** Cloudflare's speed test returned 403 to proxies and looked like a freeze in one thread.
- **macOS `nc -z`** gave false "open" results. Windows `curl` with Schannel gave false failures because of certificate revocation checks.
- **Load.** In one study 300 parallel connections made 93% of DigitalOcean look dead; at 10 parallel, 118 of 120 answered. Test slowly.
- **Residual blocks.** After a trigger your own address can be limited for minutes. Wait 15 minutes, or test from another line, before you call a server dead.
- **Old connections live on.** A ban acts on new flows. A long SSH session or tunnel that still works proves nothing.
- **Survivor bias.** "My server works since 2022" and "everything is dead" are both true for one person.
- **Checkers as a trigger.** Some users suspect that public checks attract bans. Not proven. Do not paste an unpublished spare address into public sites.
- **Wrong cause.** Mass outages of hosters happen (18 May 2026 after a raid in the Netherlands, June 2026 at several Russian hosters). Check the status page first.
- Data centre results do not speak for homes or phones.

## 14. Sources

| Topic | Source and date |
|---|---|
| Freeze, origin | [Cloudflare blog](https://blog.cloudflare.com/russian-internet-users-are-unable-to-access-the-open-internet/) 2025-06-26; [net4people/bbs 490](https://github.com/net4people/bbs/issues/490) 2025-06-27 to 2026-10 |
| Freeze, measured | [habr 1104904](https://habr.com/ru/articles/1104904/) 2026-11-10, data in [freeze-check](https://github.com/MarkSinD/freeze-check); [habr 1117762](https://habr.com/ru/articles/1117762/) 2026-12-09 on false green checks |
| Address bans | [net4people/bbs 671](https://github.com/net4people/bbs/issues/671); [habr 1105268](https://habr.com/ru/articles/1105268/) 2026-11-09; [zapret wiki](https://publish.obsidian.md/zapretwiki/DPI/vps-full-ip-block-tspu-november-2026) 2026-11-24; ntc.party topics [26706](https://ntc.party/t/26706) and [25993](https://ntc.party/t/25993) |
| Scan and SNI matrix | [habr 1117596](https://habr.com/ru/articles/1117596/) and [securitylab 585294](https://www.securitylab.ru/news/585294.php) 2026-12-09 |
| Speed of bans | [securitylab 585027](https://www.securitylab.ru/news/585027.php) 2026-12-02 |
| Amnezia's view | [post-mortem](https://amnezia.org/blog/amnezia-vpn-hybrid-attack-postmortem); [hosting investigation](https://amnezia.org/blog/hosting-issues-fall-2026-amnezia-investigation) autumn 2026 |
| TLS rule of June 2026 | [habr 1047442](https://habr.com/ru/articles/1047442/) 2026-06-15; [net4people/bbs 546](https://github.com/net4people/bbs/issues/546) |
| What TSPU recognises | [habr 1095490](https://habr.com/ru/articles/1095490/) 2026-10-16 |
| QUIC | [FOCI 2026 paper](https://www.petsymposium.org/foci/2026/foci-2026-0010.php); [net4people/bbs 654](https://github.com/net4people/bbs/issues/654) |
| Whitelists | [habr 1027276](https://habr.com/ru/articles/1027276/) 2026-04-25; [securitylab 585530](https://www.securitylab.ru/news/585530.php) 2026-12 on the 35 modem test |
| White address rentals | [digital-report](https://digital-report.ru/rkn-blocks-white-ip-vpn-bypass/) 2026-01-24, anonymous sources |
| Success rates, monthly reviews | [te-st 2026-09-30](https://te-st.org/2026/09/30/vlessmore/), [te-st 2026-11-30](https://te-st.org/2026/11/30/2602vpn/) |
| App detection, stores, roaming | [te-st 2026-04-10](https://te-st.org/2026/04/10/vpnban/), [te-st 2026-08-02](https://te-st.org/2026/08/02/vpndelete/), [te-st 2026-07-10](https://te-st.org/2026/07/10/roamingwontsaveyou/) |
| Data from apps | [Meduza](https://meduza.io/en/feature/2026/08/19/august-s-vpn-crackdown-in-russia-ran-on-data-the-country-s-own-apps-had-already-collected-on-their-users) 2026-08-19 |
| Hoster's procedure | [Selectel docs](https://docs.selectel.ru/en/dedicated/troubleshooting/tspu/) updated 2026-11-12 |
| Advertising case | [law firm note](https://bbnplaw.ru/news/396-repostil-vpn-gotov-500-000-pervoe-reshenie-ufas-po-reklame-obhoda-blokirovok.html) 2026-01-29 |
| Hosting law | [Kaspersky overview](https://www.kaspersky.ru/resource-center/preemptive-safety/vpn-providers-without-hosting); [Zona.media](https://zona.media/news/2026/10/01/vpn) 2026-10-01 on the draft |
| Traffic cap draft | [Meduza](https://meduza.io/news/2026/12/14/mintsifry-mozhet-poluchit-pravo-ustanavlivat-ogranicheniya-na-zarubezhnyy-internet-dlya-rossiyan-po-dannym-kommersanta-rassmatrivaetsya-limit-v-50-gigabayt) 2026-12-14 |

Read next: [tunnels.md](tunnels.md), [iran-filtering.md](iran-filtering.md) for the method of three vantage points, [incident response](../guides/security/incident-response.md).

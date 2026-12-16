# Censorship and DPI patterns (mainland China), and how to tell them apart

For operators whose customers connect from mainland China. Checked 2026-12-16. Every claim carries a date and a level:
**[M]** measured and published, **[R]** reported by many users, **[S]** single report or one person's opinion. **(verify)** means not confirmed.
The GFW changes by day, province and carrier. Measure your own path before you change production.

The Iranian patterns are in [iran-filtering.md](iran-filtering.md). Do not mix the two: the order in which things die is different (section 6).

## Contents
1. Signature table
2. How the GFW behaves now
3. Protocols: state and what to expect
4. Diagnostic procedure (vantage points inside the mainland)
5. Choose today
6. What dies first
7. Carrier routes and return paths
8. Measurement pitfalls
9. Legal facts an operator must know
10. Sources

## 1. Signature table

| Symptom | Likely cause | Check | What to do |
|---|---|---|---|
| Ping works, every TCP port of one server times out from the mainland, works from Hong Kong | IP blackholed for TCP, often one direction only | tcpdump on the server: SYN arrives, SYN-ACK leaves, no ACK | section 4, step 5. UDP or IPv6 of the same host often still lives. New address only after you know why |
| One port times out, the others work | port block, the step before an IP block | TCP test to a second port on the same address | move that inbound to another port, then look at the protocol on the old one |
| TLS handshake reset right after ClientHello, for one name only | SNI block (national or provincial) | same address with another SNI | another domain. Do not burn the second name on the same address |
| Reset only from Henan, other provinces fine | provincial firewall | test point in Henan and one outside | split the ClientHello into TLS records, or use another domain |
| Name resolves to a foreign address that is not yours | DNS injection | query a resolver abroad over UDP from the mainland, compare with DoH | domain is on the DNS list. Put an IP or a fresh domain in the subscription |
| Works for seconds, then the same client cannot reach the same port for about 3 minutes | residual block after a match | wait 180 s without any packet, retry | the protocol is being matched. Change the protocol, not the port |
| Shadowsocks, VMess over plain TCP or obfs dies, TLS on the same host lives | fully encrypted traffic heuristic | section 2.1 | wrap it in real TLS |
| QUIC fails for one SNI, works for another | QUIC SNI block | `curl --http3-only` with two names | another SNI, or a client that splits the ClientHello. Section 2.4 |
| UDP works, then everything UDP stops for minutes on one home line | carrier QoS or a P2P trigger | another UDP service on the same line at the same moment | TCP node as fallback, reconnect PPPoE, stop P2P on that line |
| Good by day, 5 to 30% loss from 20:00 to 23:30 | congestion on the ordinary backbone | `mtr` in both directions by day and by night | return route, section 7. A protocol change does not create capacity |
| All foreign TCP 443 is reset for an hour, for everyone | national event, as on 2025-08-20 | port 22 or 8443 to the same host works | tell customers, wait. Keep one non-443 port ready |
| Many servers of one popular host die on one morning | range block in a sensitive period | a neighbour address in the same /24 | do not mass-reinstall. Another network, UDP, IPv6. Often released after days |
| Mainland entry server is shut down by its provider | forwarding traffic pattern or a missing filing | provider ticket | legal section 9, [china-relays.md](../guides/tunnels/china-relays.md#8-when-the-entry-is-shut-down) |

## 2. How the GFW behaves now

### 2.1 Fully encrypted traffic [M]

Published at USENIX Security 2023. The GFW looks at the first TCP payload of the client and blocks what looks like random bytes. A connection is **exempt** when one of these holds:

| Rule | Exempt when |
|---|---|
| Bit density | average set bits per byte is 3.4 or less, or 4.6 or more |
| Start | the first six bytes are printable ASCII |
| Share | more than half of the bytes are printable ASCII |
| Run | more than 20 contiguous bytes are printable ASCII |
| Protocol | it starts like TLS or HTTP |

- It acts on about a quarter of matching connections, and only towards ranges of popular data centres.
- After a match the 3-tuple (client address, server address, server port) is blocked for 180 seconds.
- It looks at TCP. Random-looking UDP was not affected in that study.
- Padding tricks that break one rule work until the rule changes. Real TLS is the stable answer.

### 2.2 DNS [M]

- Injected answers for blocked names, at the border, for UDP queries. The injected addresses are random foreign addresses.
- HTTPS (type 65) queries get injected answers too (net4people #598, 2026-03-22), so do not build on ECH keys fetched over plain DNS.
- The Cloudflare resolver `1.1.1.1` has been blocked since 2023-10-01 (gfw.report). Foreign DoH is unreliable.
- Consequence: the name of a node must resolve through a **domestic** resolver, and everything else through the tunnel.

### 2.3 TLS SNI and HTTP Host [M]

- National: RST injection and residual blocking on the SNI. Suffix rules: one bad subdomain can take the whole registered domain with it, so never share the panel domain with nodes or other projects.
- **Henan** (IEEE S&P 2025): a second firewall for traffic leaving the province, seen since August 2023. It sends one RST+ACK with a 10-byte payload to the client, needs a TCP header of exactly 20 bytes, and blocked 4.2 million names cumulatively, including generic second-level suffixes. The same study found no such device in Beijing, Shanghai, Guangdong, Zhejiang, Jiangsu and Sichuan.
- Fujian: net4people #651 (2026-08-20), **[S]**.
- TLS record fragmentation passed both in that study. Later some networks reset fragmented hellos (net4people #550, December 2025, **[S]**). Treat fragmenting as a repair for one name, not as a transport.

### 2.4 QUIC [M]

USENIX Security 2025:

- Since 2024-04-07 the GFW decrypts the QUIC Initial packet, reads the SNI and drops the 3-tuple (client address, server address, server port) for 180 seconds.
- It has its own name list, about 60% of the size of the DNS list. Names of Hysteria and custom domains of its users were on it.
- Packets with a source port lower than the destination port were ignored.
- The blocking rate follows load: strongest in the early morning, weakest by day.
- A ClientHello spread over several QUIC frames or packets passed. quic-go did this from v0.52.0 (2025-05-23), and Hysteria, TUIC, sing-box and Xray inherited it.
- **New, [S] with packet captures:** since 2026-11-17 the GFW injects forged CONNECTION_CLOSE and Version Negotiation packets for SNI `x.com`, and splitting no longer helps there. A scan of 10,000 popular names on 2026-12-14 found only that name (net4people #689). This can be a trial for a wider rule.

### 2.5 Active probing and passive scoring

- Active probes against Shadowsocks are documented in detail (gfw.report, 2020) **[M]**: replays and random lengths, from many addresses, hours or days after the first real connection. A server must answer a stranger like an ordinary web server, or stay silent in the same way every time.
- Today most blocks are explained by passive features plus the reputation of the range. There is no public measurement of the weights. A maintainer of Xray posted his own guess in March 2026 **[S]**: popular circumvention hosting and panels on plain HTTP weigh most, then traffic that flows back to China, SSH from China, an SNI that does not fit the network, and a wrong client fingerprint.
- These are cheap to avoid, so avoid them: no panel on HTTP, no SSH from a mainland address, no traffic back into China through the exit.

### 2.6 TLS inside TLS [M as a method, R as practice]

A TLS handshake inside a TLS tunnel leaves a pattern of sizes and directions. [Academic work](https://www.usenix.org/conference/usenixsecurity24/presentation/xue-fingerprinting) (USENIX Security 2024) shows it can be classified. In October 2022 TLS-based servers were blocked in large numbers (gfw.report). Vision, padding and multiplexing exist for this reason. Plain Trojan and VMess over WebSocket and TLS have no such protection.

### 2.7 Port first, then address [R]

A typical chain: the port is dropped, the operator moves to a new port, after a few moves the address is dropped for TCP. Each fast move on the same address with the same protocol teaches the filter. Stop after the second port.

### 2.8 The port 443 event of 2025-08-20 [M]

From about 00:34 to 01:48 Beijing time (74 minutes) forged RST+ACK packets cut every **new** TCP connection to port 443 abroad, whatever the content. Ports 22, 80 and 8443 were not touched. The device did not match known GFW fingerprints, so it was a new or misconfigured one. Lesson: a fleet that lives only on 443 has one shared failure.

### 2.9 Sensitive periods

| Period | What was seen | Level |
|---|---|---|
| 2026-03-04, opening of the yearly political sessions | popular VPS ranges blocked. One operator counted hundreds of REALITY addresses in one day while other protocols lived | [R], the count is [S] |
| 2026-04 | pressure on relays and cross-border lines, section 9 | [R], documents leaked, not confirmed officially |
| 2026-05-22 | AnyTLS nodes reported as identified, also fresh self-signed ones | [R], second-hand |
| 2026-10-26 to 10-29, party plenum | TCP over IPv4 blackholed to many popular hosts. Ping fine, SYN arrives, reply lost. UDP and IPv6 mostly alive, some Hysteria2 also dead. Many paths back on 2026-11-02 | [R] |
| about 2026-11-17 | another wave, mainly TCP | [S] |

Expect the same around 4 June, 1 October, the sessions in March and any plenum. Before such a week: lower the DNS TTL, have a second network ready, have one UDP and one IPv6 node in every subscription, freeze changes.

There is no agreed cause for the October wave. Some users blame the protocol, others the address range. Neighbour addresses that never ran a proxy were down too in several reports, which points to the range. **Do not sell a protocol change as the cure.**

### 2.10 Limits on the customer side

- P2P over TCP can make all new foreign TCP of that customer fail, P2P over UDP does the same to UDP (net4people #583, 2026-02-27, **[R]**). A new PPPoE session or flight mode clears it.
- Heavy foreign flows can be slowed for a while (net4people #520, September 2025, **[R]**).
- Carrier modems of China Telecom and China Unicom were found with plugins that collect DNS and SNI (net4people #691, 2026-11-25, **[S]** with firmware analysis). A customer's own router behind a bridged modem is better than the carrier's box.

## 3. Protocols: state and what to expect

State in the mainland, December 2026. Reports, not measurements, unless marked.

| Protocol | What speaks for it | What speaks against it | Use as |
|---|---|---|---|
| REALITY + Vision | no certificate, good against probes | many addresses lost in March and October. Weak when the borrowed name does not fit the network: the check "does this name resolve to this network" is public (net4people #668, 2026-09-25) and nDPI has it. No proof that the GFW uses it | one of two or three. Own domain, or a target in the same network. No `apple.com` or `icloud.com` on a cheap VPS |
| XHTTP behind a CDN | the address blocked is the CDN's, cheap to change | CDN terms, speed at night, see [cdn guide](../guides/direct/xhttp-ws-grpc-cdn.md) | reserve path |
| Hysteria2, TUIC | survived the October wave for most users | QUIC SNI list, carrier UDP limits, some ports dropped | main or second path. Port hopping helps against port blocks, not against per-line UDP limits |
| AnyTLS | padding against TLS-in-TLS, wide client support | self-signed examples spread everywhere. Reports of identification since 2026-05-22 | with a real certificate and a real domain only |
| NaiveProxy | traffic is Chromium's own network stack | needs Caddy with the author's forward proxy. Few mobile clients. The client must be close to the current Chrome | good second path for technical users |
| Trojan | simple, works behind nginx | no protection against TLS-in-TLS, Go client fingerprint | with uTLS, behind your own site. Not new |
| SS-2022, SS-AEAD | fast, light | matches section 2.1 over TCP to popular ranges | **inside** a private line or a tunnel only |
| ShadowTLS v3 | real handshake of another site | same name and network mismatch as REALITY. Reference code had its last push on 2025-04-25 | do not start new |
| VMess | old clients | plain TCP matches section 2.1, needs clock within 90 s | migrate away |
| WireGuard, OpenVPN, AnyConnect | built-in clients | easy to recognise. Pass in some areas and not in others (net4people #558) | office use, not for sale |

**Upstream support matters.** The Xray maintainers say the project targets Russia and Iran, that use in mainland China is not supported and "strictly forbidden", and that they will not react to GFW events (Project X channel, 2026-02-07 and 2026-07-05). Newer REALITY servers refuse old clients by default, which can cut mihomo and sing-box users after a server update. Before you update Xray on a fleet with Chinese customers, test with the clients they really use, and read the release notes for the minimum client version. A published test of November 2026 (docs of SSPanel-UIM): a REALITY node on Xray 26.10 worked with mihomo 1.19.34 and failed with sing-box 1.14.4. With an Xray server from 26.9 on, mihomo needs `support-x25519mlkem768: true` in `reality-opts` **[S]**.

Server recipes stay in the direct guides: [vless-reality.md](../guides/direct/vless-reality.md), [hysteria2-tuic.md](../guides/direct/hysteria2-tuic.md), [trojan-vmess-shadowsocks.md](../guides/direct/trojan-vmess-shadowsocks.md).

## 4. Diagnostic procedure (vantage points inside the mainland)

You need at least two carriers. One test host is one line, not "China".

| Vantage point | What it is good for | Limit |
|---|---|---|
| **CN-home**: a customer's or a colleague's home line, per carrier | the truth | needs a person |
| **CN-host**: a small mainland cloud server | scripts, 24 h loss graphs | business networks are filtered and routed differently from homes |
| **Web probes** (itdog, 17ce, ping.pe and similar) | TCP and ping from many provinces in a minute | host lines, shared probes. Your address and port become visible to the service |
| **HK or JP host** | control: is the server up at all? | says nothing about the GFW |
| **The exit itself** | tcpdump, return route | |

Do not run SSH sessions from the mainland host straight to the exit. Use a jump host abroad.

**Step 1. Control.** From Hong Kong or Japan: does the full protocol work? If not, it is your server.

**Step 2. Ping and TCP from the mainland**, to the node port, to a second open port, and to a closed port:

```bash
H=198.51.100.20
ping -c 20 -i 0.5 "$H" | tail -2
for p in 443 8443 2096; do
  printf '%s ' "$p"
  curl -s -o /dev/null -m 6 --connect-timeout 5 -w 'connect=%{time_connect} exit=%{exitcode}\n' "telnet://$H:$p" </dev/null
done
```

`connect` above zero means the port opened (exit 28 is then only the end of the waiting time). `connect=0.000000` with exit 28 is a timeout. Exit 7 is a refusal, so packets do reach the host.

**Step 3. Name.** The same address with your SNI and with a neutral one. Wait 180 s between a failed test and the next one to the same port.

```bash
for s in node.example.com www.example.org; do
  printf '%s ' "$s"
  curl -sk -o /dev/null -m 8 --resolve "$s:443:198.51.100.20" -w '%{http_code} tls=%{time_appconnect}\n' "https://$s/"
  sleep 185
done
```

**Step 4. DNS.** Compare a domestic resolver with your authoritative server:

```bash
dig +short node.example.com @223.5.5.5
dig +short node.example.com @ns1.example.com
dig +short HTTPS node.example.com @223.5.5.5
```

**Step 5. Direction.** On the exit, while the mainland host connects (203.0.113.50 is its address):

```bash
tcpdump -ni any -c 40 "host 203.0.113.50 and (tcp port 443 or udp port 443)"
```

| On the exit you see | Meaning |
|---|---|
| nothing | dropped on the way in, or a wrong address |
| SYN in, SYN-ACK out, SYN again | the reply is dropped: one-way block of your source address for TCP |
| handshake, ClientHello, then RST with an odd TTL | injected reset: name or protocol |
| handshake and data, then silence, then retransmits | residual block or loss. Compare with step 6 |
| UDP both ways, TCP not | the October 2026 pattern: give users the UDP node now |

**Step 6. Time.** 20 requests by day and 20 at 21:30. Loss only at night is a route problem, section 7.

**Step 7. Neighbour.** Test an address next to yours in the same /24 that runs an ordinary website. If it is dead too, the range is blocked. Moving your port will not help.

| CN ping | CN TCP node port | CN TCP other port | CN UDP | HK | Verdict |
|---|---|---|---|---|---|
| ok | fail | ok | ok | ok | port block |
| ok | fail | fail | ok | ok | address block for TCP |
| fail | fail | fail | fail | ok | full address or range block, or no route from that carrier |
| ok | ok, TLS reset | ok, TLS reset | ok | ok | name block |
| ok | ok | ok | ok | ok | not blocked. Look at the client, DNS and rules: [support-playbook-zh.md](../guides/clients/support-playbook-zh.md) |
| any | any | any | any | fail | server problem |

## 5. Choose today

| You have | Do this |
|---|---|
| One VPS, a few users | REALITY with your **own** domain on TCP 443, plus Hysteria2 with a real certificate on UDP, plus IPv6 for both. Auto-select in the client |
| A paid service | at least two networks per region, two protocol families (one TCP, one UDP), separate domains for panel, subscription and nodes |
| Customers on China Mobile | a return path over CMIN2 or a Hong Kong entry, then measure UDP per province |
| Quality at night matters | buy the return route first (section 7), then tune |
| Budget for a private line | domestic entry, private line, plain forwarding inside: [china-relays.md](../guides/tunnels/china-relays.md). Read section 9 first |
| Users who travel through Henan, or campus networks | a second domain name and one Hysteria2 node |

Rules that cost nothing:

1. The panel and the subscription never share an address or a registered domain with the nodes.
2. No panel on plain HTTP, no default paths, SSH only from a jump host abroad.
3. Block traffic from the exit **to** mainland addresses, except what the service needs.
4. Two client families tested before every server update: mihomo and sing-box.
5. Never reuse a blocked domain on a new address.

Server side block of return traffic, Xray routing rule. Put it first. Impact: customers cannot open mainland sites through the node, so the client rules must send those direct. Rollback: remove the rule and restart.

```json
{
  "type": "field",
  "ip": ["geoip:cn"],
  "outboundTag": "block"
}
```

## 6. What dies first

Order seen in 2025 and 2026, from many reports **[R]**:

1. Shadowsocks and VMess over bare TCP, within hours on a popular range.
2. Plain TLS proxies with a young domain and a cheap address, in a sensitive week.
3. TCP of the whole address, then of the whole range.
4. UDP to the same address, if at all.
5. IPv6 of the same host, last.

In Iran UDP and IPv6 are often the first to go. In China in October 2026 they were the survivors. A fleet that serves both countries needs both kinds of node.

## 7. Carrier routes and return paths

The speed a Chinese customer feels is mostly decided by the **return** path (server to China). The server's provider chooses it, not you.

| Carrier | Network | ASN | Where you meet it |
|---|---|---|---|
| China Telecom | ordinary backbone, "163" | AS4134 | cheap, full in the evening |
| | CN2 | AS4809 | GIA: CN2 for the whole international and domestic part. GT: CN2 abroad, then 163 at home |
| | CTGNet, the international arm | AS23764 | newer hand-off in front of CN2 or 163 |
| China Unicom | ordinary backbone, "169" | AS4837 | often the best value for money |
| | CUII, "A network" | AS9929 | premium |
| | China Unicom Global | AS10099 | hand-off abroad |
| China Mobile | domestic backbone | AS9808 | the last part for all Mobile users |
| | CMI | AS58453 | ordinary international |
| | CMIN2 | AS58807 | premium |
| China Broadnet | CHINABTN | AS7641 (verify for mobile users) | young network. How its users leave the country differs by city (verify) |

ASN names checked in RIPEstat on 2026-12-16. GIA and GT are market words, not official classes. Sellers mix them, so test.

**IPLC and IEPL** are private circuits sold by the carriers. Traffic enters in the mainland and leaves abroad without crossing the public border filter. What is sold under these names to small buyers is usually a share of a line, or only a tunnel over CN2. Ask for: the carrier contract type, the entry and exit city, guaranteed bandwidth, what happens when the line is closed. The legal use is narrow, section 9.

### Test the return route

From the exit towards a customer address of each carrier. Use an address that you are allowed to test, for example your CN-host or a customer who agreed (203.0.113.50 here):

```bash
nexttrace --tcp --port 443 203.0.113.50
mtr -rwzbc 100 -T -P 443 203.0.113.50
```

Read the ASN column from the exit towards home:

| Path in the trace | Read it as |
|---|---|
| AS4809 until the last one or two hops | CN2 GIA |
| AS4809 first, then several AS4134 | CN2 GT |
| only AS4134 | 163 |
| AS9929 | CUII |
| AS4837 | 169 |
| AS58807, then AS9808 | CMIN2 |
| AS58453, then AS9808 | CMI |
| through Tokyo, Los Angeles or Frankfurt for a Hong Kong server | detour. Ask the provider, or leave |

- Trace all three carriers. "CN2" in an offer often means Telecom only.
- Trace with TCP to a real port. ICMP and TCP can take different paths, and many carrier hops do not answer.
- Forward and return paths differ. Run the same from the mainland to the server.
- Repeat at 21:00. Providers move traffic at peak, and some change the route after the refund period.
- Helpers that print the line type: [NextTrace](https://github.com/nxtrace/NTrace-core) (GPL-3.0) and [oneclickvirt/backtrace](https://github.com/oneclickvirt/backtrace) (Apache-2.0). Their authors say that the final judgement is manual.

### UDP limits by carrier

Public data is thin. Single reports from 2025: China Telecom home lines that drop all UDP for minutes after some volume, also with port hopping. China Mobile lines with about 2 Mbit/s for UDP between provinces, and upload limits outside a whitelist. Measure per province and keep a TCP node:

```bash
iperf3 -c 198.51.100.20 -p 5201 -u -b 50M -t 30 -R
```

## 8. Measurement pitfalls

- **A data centre is not a home.** Cloud networks in the mainland see other filters and other routes.
- **Residual blocks** make the next three tests fail too. Wait 180 seconds or use another client address.
- **Probabilistic blocks** need 20 tries. One success proves nothing.
- **Time of day.** The QUIC rule is weakest at noon. Night loss is not censorship.
- **Ping is not service.** In October 2026 ping was clean while TCP was dead.
- **"Port open" from a web probe** says that a SYN-ACK came back, not that your protocol survives ten minutes of use.
- **A test leaks.** A probe from the mainland with the real protocol to a hidden spare server links the spare to you. Test spares with plain HTTPS first.
- **Anecdotes of one day** (forum threads, channels of sellers) name the protocol their author sells. Look for neighbours, other carriers and dates.
- **Middle boxes of the customer**: carrier modem, company firewall, "anti-fraud" filters of the carrier. Try mobile data before you blame the border.

## 9. Legal facts an operator must know

Facts with sources, no legal advice. Take a lawyer before you place equipment, staff or payments in the mainland.

| Text | What it says | Status |
|---|---|---|
| [Interim Provisions on International Networking](https://www.cac.gov.cn/1996-02/02/c_126468621.htm), art. 6 and 14 | direct international connection must use the channels of the national public network. Art. 14: police may order the stop, warn, fine up to 15,000 yuan and take illegal income | in force since 1996 |
| [MIIT notice 2017 No. 32](https://www.cac.gov.cn/2017-01/23/c_1120366809.htm) | no private or leased lines, VPN included, for cross-border business without approval. International private lines sold by carriers are for the internal office use of the buyer, not for linking data centres or platforms to sell service | in practice still the reference for IPLC and IEPL |
| [Regulation on Network Data Security](https://www.cac.gov.cn/2024-09/30/c_1729384452307680.htm), art. 39 | nobody may provide programs or tools made to break or avoid the technical measures against cross-border data risks, or knowingly give technical support to that | in force since 2025-01-01 |
| [Cybersecurity Law, amended](https://www.cac.gov.cn/2026-01/02/c_1769093523987578.htm) | heavier liability. Amended 2025-10-28 | in force since 2026-01-01 |
| [Draft law on preventing cybercrime](https://www.secrss.com/articles/87497), art. 44 | nobody may make, sell or provide equipment, software, tools, lines or services that help others to obtain blocked foreign information. The draft also reaches foreign providers who serve users in China | draft of 2026-01-31. Not law at the time of the check (verify the state) |
| Criminal Law, art. 285(3) | used by courts against sellers of access. [Published example](https://www.secrss.com/articles/5720): nine months and a 5,000 yuan fine for a profit of about 14,000 yuan. Art. 225 and 287-2 appear too (verify) | case law differs by place |
| ICP filing | a website on a mainland server needs a filed domain. An unfiled domain on ports 80 and 443 gets cut by the host | host policy and MIIT rules |

Enforcement against plain users exists and is usually small: a warning and 500 yuan in one case published in April 2026 (net4people #604). Sellers and people who run servers in the mainland carry the real risk.

**April 2026.** Leaked notices, summarised by [Chinascope](https://chinascope.org/archives/40480) and also reported by RFA, describe provincial orders to carriers and data centres: cut cross-border forwarding at once, no refund, stop servers whose traffic is symmetric. China Telecom in Guangdong had been told to clean up cross-border lines in March. No authority confirmed these papers **[R]**. Many relay sellers lost entries in those weeks. Plan every mainland entry as something that can vanish in one hour.

For your customers' safety: keep no traffic logs, collect no real names, never ask for an ID picture, and say in the terms that local law applies to them.

## 10. Sources

Measured:
- [How the Great Firewall of China Detects and Blocks Fully Encrypted Traffic](https://gfw.report/publications/usenixsecurity23/en/), USENIX Security 2023
- [Exposing and Circumventing SNI-based QUIC Censorship](https://gfw.report/publications/usenixsecurity25/en/), USENIX Security 2025
- [A Wall Behind A Wall: Emerging Regional Censorship in China](https://gfw.report/publications/sp25/en/), IEEE S&P 2025
- [Unconditional port 443 block of 2025-08-20](https://gfw.report/blog/gfw_unconditional_rst_20250820/en/)
- [Fingerprinting Obfuscated Proxy Traffic with Encapsulated TLS Handshakes](https://www.usenix.org/conference/usenixsecurity24/presentation/xue-fingerprinting), USENIX Security 2024
- [How China Detects and Blocks Shadowsocks](https://gfw.report/blog/gfw_shadowsocks/), 2020

Reports and discussion, opened in December 2026:
- net4people/bbs: [#519](https://github.com/net4people/bbs/issues/519) (Geedge leak), [#550](https://github.com/net4people/bbs/issues/550), [#558](https://github.com/net4people/bbs/issues/558), [#583](https://github.com/net4people/bbs/issues/583), [#598](https://github.com/net4people/bbs/issues/598), [#604](https://github.com/net4people/bbs/issues/604), [#651](https://github.com/net4people/bbs/issues/651), [#668](https://github.com/net4people/bbs/issues/668), [#689](https://github.com/net4people/bbs/issues/689), [#691](https://github.com/net4people/bbs/issues/691)
- V2EX: [October 2026 wave](https://www.v2ex.com/t/1251991), [REALITY with an own domain also port-blocked](https://www.v2ex.com/t/1252881), [AnyTLS in May 2026](https://www.v2ex.com/t/1214944), [cross-border lines in March 2026](https://www.v2ex.com/t/1199638), [China Mobile upload limits](https://www.v2ex.com/t/1118730)
- XTLS: [discussion 5758](https://github.com/XTLS/Xray-core/discussions/5758) (March 2026), channel posts [1513](https://t.me/projectXtls/1513) (2026-02-07) and [3373](https://t.me/projectXtls/3373) (2026-07-05)
- Route classes: [RIPEstat](https://stat.ripe.net/), [backtrace](https://github.com/zhanghanyun/backtrace)

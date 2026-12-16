# Filtering worldwide: countries, networks, and how to prove a block

Checked 2026-12-16. Filtering changes within days and differs by operator. Treat every row as a hypothesis to test on the customer's own network, not as a fact about today.

This file covers the world outside the three countries with their own file: [Iran](iran-filtering.md), [Russia](russia-filtering.md), [China](china-filtering.md).

| Label | Meaning |
|---|---|
| **measured** | a published data set or study, or our own query of public OONI data |
| **many reports** | several independent users, services or newsrooms |
| **single report** | one source, one vendor or one person |
| **(verify)** | not confirmed at a primary source, check before you act on it |

Legal lines are pointers to sources, not legal advice. Ask a local lawyer before you sell in a country or host in it.

## Contents
1. Country table
2. How to read the OONI numbers here
3. Country notes
4. Networks that filter without a state behind them
5. Streaming and bank sites that reject datacentre addresses
6. Diagnostic procedure for any country
7. Age checks, site blocking and logging rules in Western countries
8. Choosing a setup when you know little
9. Sources

## 1. Country table

"Last evidence" is the newest date of data or text behind the row.

| Country | What is blocked, and how | What tends to work | Duty on operators | Last evidence |
|---|---|---|---|---|
| **Turkey** | Named commercial VPN services by regulator order, mostly their sites and known servers | Own server on a fresh address. Psiphon and Tor connect on most networks (measured) | No licence law in force that we could confirm. A draft exists | 2026-12-16 |
| **Pakistan** | Unlicensed VPN services, Signal, Telegram, Tor. OpenVPN and WireGuard fail often | TLS on TCP 443, obfuscated transports. Differs a lot by operator | Licence class for VPN providers since November 2025 | 2026-12-16 |
| **UAE** | VPN and Tor sites, Tor on one operator, Signal on the other, voice calls in WhatsApp and FaceTime | VPN tools themselves mostly connect (Psiphon, measured) | Using a masked address for a crime is a heavy offence | 2026-12-16 |
| **Oman** | Signal, VPN and Tor sites | Psiphon and Tor mostly connect (measured) | Approval rules (verify) | 2026-12-16 |
| **Saudi Arabia, Qatar, Kuwait** | Saudi: some VPN sites and the Tor site. Qatar and Kuwait: little seen, few tests | Ordinary protocols | No source found for a VPN licence (verify) | 2026-12-16 |
| **Belarus** | Tor almost fully, many VPN sites, some VPN apps at political dates | Psiphon connects (measured). Plan for election weeks | Blocking basis since 2015 | 2026-12-16 |
| **Turkmenistan** | Very large IP ranges, plus any foreign address with noticeable traffic | Nothing reliable. Low traffic lives longer | Selling VPN is a personal risk for local staff | 2026-08-31 |
| **Myanmar** | VPN protocols and apps by DPI, Tor, VPN sites | Varies by network, new addresses die in hours | Permission needed to provide VPN, criminal penalties | 2026-12-16 |
| **Egypt** | OpenVPN, L2TP, PPTP, WireGuard by DPI. Tor. Some VPN sites | TLS on TCP 443, obfuscated WireGuard | No VPN licence found (verify) | 2026-12-16 |
| **India** | No national VPN block. District bans in Jammu and Kashmir. Regional shutdowns | Ordinary protocols | Five years of subscriber records for public VPN providers | 2026-12-16 |
| **Venezuela** | VPN and Tor **websites**, Signal, by DNS, HTTP and IP, per operator | The tunnels connect. Change DNS and the sales domain | No VPN licence found | 2026-12-16 |
| **Ethiopia** | Nothing against VPN sites today. DPI with VPN rules was deployed | Ordinary protocols, keep a TLS fallback | No source found | 2026-12-16 |
| **Tanzania** | X, Telegram, Signal, part of VPN sites | Psiphon and Tor connect (measured) | VPN use had to be registered in 2023 | 2026-12-16 |
| **Uganda** | Full shutdown 13 to 18 January 2026 around the election | Nothing passes a full shutdown | Operators were told to disable VPN on mobile | 2026-12-16 |
| **Iraq, Jordan** | Telegram since 16 November 2026 | Ordinary VPN. Demand jumps on the day of a block | Iraq: sources conflict on a VPN ban (verify) | 2026-11-20 |

## 2. How to read the OONI numbers here

Numbers such as "187 of 12,873" are **anomalies of all tests**, from our own queries of the public OONI API on 2026-12-16. Window: tool and messenger tests 2026-09-15 to 2026-12-16, websites 2026-10-15 to 2026-12-16.

- An anomaly is a test that failed in a suspicious way. It is not proof of a block.
- The baseline is not zero. In the same window Tor showed 17,992 of 206,049 in the USA, about 9%, and 1,463 of 50,296 in the UK, about 3%. Read a country against that.
- **Do not use the `openvpn` test as blocking evidence.** It is marked experimental in the OONI specification, and it returned an anomaly in 100% of tests everywhere, including 6,859 of 6,859 in the USA and 3,398 of 3,398 in the UK.
- A blocked VPN **website** says nothing about the tunnel. Venezuela is the clearest case.
- Split by network before you conclude. National averages hide opposite operators (section 3, UAE).

## 3. Country notes

### Turkey
- A regulator letter of 2023-11-23 told operators to cut 16 VPN services, based on Law 5651. A court case about it is still open at the Council of State after a ruling of 2025-12-30 (İFÖD EngelliWeb report, July 2026, one source with documents).
- The same report found that 454 server addresses of 26 services were blocked in 2023. The block is a **list of names and addresses**, not a general protocol block.
- Measured: site of Proton VPN 492 of 630, NordVPN 439 of 624, Mullvad 92 of 611. Psiphon connects (187 of 12,873). Tor 846 of 16,045.
- Networks differ: for the Proton VPN site AS9121 shows 204 of 214, AS12735 shows 0 of 65. Almost all Telegram anomalies sit in one network, AS210517 (1,950 of 1,973).
- Law: a draft of April 2026 would define VPN services in Law 5809 and put them under the regulator, with throttling for unpaid fines. We found no report that it passed. One law firm page says licensing already applies, the others say draft **(verify)**.
- **Do:** own address, own domain, no brand name of a blocked service in the hostname. Keep one TLS method next to WireGuard.

### Pakistan
- November 2025: the regulator (PTA) started to issue VPN provider licences, class "CVAS-Data". Dawn named five companies (2025-11-13).
- Proton says its apps have been restricted since 2025-12-22 (vendor statement, reported by TechRadar, January 2026). Freedom House 2026 also lists blocked VPNs.
- One vendor's data, seen on a local tech site updated 2026-01-05: OpenVPN and WireGuard over UDP mostly fail, WireGuard over TCP works in about 60% of tries, a TLS-like mode in about 80%. PTCL and Zong were strictest. **Single report.**
- Measured: Tor 4,163 of 4,167, Telegram 4,505 of 4,525, Signal 4,382 of 4,522. Psiphon is blocked on some networks only: AS136525 194 of 194, AS9541 3 of 894.
- Amnesty and a USENIX Security 2026 paper tie the filter to exported Chinese DPI. Expect application signatures, not only ports.
- **Do:** offer TCP 443 with real TLS first, UDP second. Test on each operator before you promise it. A commercial VPN sold openly inside the country needs a licence question answered first.

### UAE and the Gulf
- Voice: WhatsApp calls, Viber and FaceTime were blocked, while a list of business call apps was allowed (Freedom House 2024, quoting the regulator's list of 2023 and 2024). We could not open a newer regulator page **(verify)**.
- OONI's WhatsApp test is normal in the UAE (42 of 3,186). It tests chat and registration, not calls. A user who says "WhatsApp is blocked" usually means calls.
- The two operators filter differently. Tor: AS5384 1,408 of 1,438, AS15802 121 of 1,220. Signal is the reverse: AS15802 1,214 of 1,233, AS5384 459 of 1,462.
- VPN sites are blocked (Proton VPN 113 of 122, NordVPN 108 of 122, Mullvad 114 of 123). Psiphon connects (36 of 2,454).
- Law: Article 10 of Federal Decree-Law 34 of 2021 punishes hiding behind another network address **in order to commit a crime or avoid its discovery**, with prison and AED 500,000 to 2,000,000 (Public Prosecution warning, Gulf News 2024-12-23). Freedom House adds that using a VPN for banned call services is punishable. So do not advertise "free calls in Dubai" as a product.
- Oman, measured: Signal 871 of 873, NordVPN site 42 of 42, Proton VPN site 29 of 42, Psiphon 18 of 318. Many sites repeat a fine of 500 rial for private use. It comes from a 2010 draft **(verify)**.
- Saudi Arabia, measured: NordVPN site 214 of 234, torproject.org 182 of 186, Proton VPN site 19 of 165, Tor 698 of 4,137.
- **Do:** for call quality, choose a nearby exit and UDP if it passes. See [gaming and DNS](gaming-and-dns.md) for jitter checks.

### Belarus
- A resolution of February 2015 lets the state block anonymisers, VPN and Tor. In practice they stayed reachable until 2024 (Freedom House 2024).
- May 2024: Psiphon, Turbo VPN, HUB VPN and TunnelBear stopped during an opposition vote. January 2025: sites outside the national domain were cut around the presidential election (Freedom House 2025, Access Now 2025).
- Measured now: Tor 8,046 of 8,507, Snowflake 28 of 40, Psiphon 91 of 7,862. Sites: Proton VPN 270 of 287, NordVPN 2 of 356, Mullvad 2 of 322.
- **Do:** plan two unrelated methods before every political date. A ban that arrives for one weekend needs no new protocol, only a second path already installed.

### Turkmenistan
- Human Rights Watch (World Report 2026): VPNs, games, antivirus updates and thousands of addresses are blocked. A 2023 study of 15.5 million domains found more than 122,000 blocked (measured).
- Field report on net4people, September 2025 with follow-ups to 2026-08-31: VLESS, Reality, Hysteria2 and ICMP all died on every address, in hours to weeks. The writer thinks that **moderate traffic to one foreign address is the trigger**, whatever the protocol. A low-traffic AmneziaWG link of about 500 MB a month lived for almost two years. **Single report**, one more user agrees.
- Press reports say working keys are sold for about 50 USD a month and full access for up to 2,000 USD, and that officials profit (Times of Central Asia, 2026-08-12).
- OONI had one test in our window and RIPE Atlas had no connected probe. Nobody can measure this country for you.
- **Do:** do not sell "unlimited" here. Many addresses, little traffic on each, refund policy in writing.

### Myanmar
- DPI blocking of VPN protocols started 2024-05-30 (net4people, Justice for Myanmar). Leaked vendor files show 55 "high priority" apps to block and equipment in about 30 data centres by the end of 2023 (InterSecLab, September 2025).
- Field report, November 2025: a new private server worked for five hours, then its address was dead. **Single report.**
- Measured: Tor 1,589 of 1,897. Psiphon 625 of 1,101, but 190 of 229 on AS9988 and 4 of 133 on AS136210.
- Law: the Cybersecurity Law is in force since 2025-07-30 (Allen & Gledhill). Providing VPN without permission: one to six months of prison, a fine of MMK 1 to 10 million, or both, and fines for companies. Law firms say the law targets providers, not users. Phone checks for VPN apps on the street are reported all the same.
- **Do:** protect people first. Plain app names, no customer list on a phone, no payment trail in a local chat. Never ask a customer in Myanmar to run tests without telling them the risk.

### Egypt
- L2TP and PPTP were blocked from August 2022 and OpenVPN from 2022-10-03 by DPI (SMEX, 2023-08-16). WireGuard is reported blocked since about 2021 by its handshake size and fixed header (net4people 297, vendor posts) **(verify)**.
- Measured: Tor 4,494 of 4,922, Psiphon 24 of 4,102, Proton VPN site 69 of 129, Mullvad site 7 of 131.
- Calls: the regulator spoke of lifting the VoIP ban in December 2024. It was not lifted by 2025-05-31 (Freedom House 2025).
- Home lines slow down hard after the monthly quota. That is billing, not a VPN block. A thread of November 2026 documents it.
- **Do:** AmneziaWG or a TLS method instead of plain WireGuard. Ask "is your quota used up?" before you debug.

### India
- The CERT-In directions of 2022-04-28 oblige VPN, VPS, cloud and data-centre providers to keep validated subscriber data for five years after the customer leaves: names, hire period, addresses given, purpose, contact data. Logs of systems stay 180 days, incidents go out within six hours.
- The official FAQ of May 2022 limits the VPN rule to providers of proxy-like internet access to the general public. Company VPNs are outside it. We read the FAQ through law firms, the government server did not answer us **(verify)**.
- Big brands answered by removing servers from India. A server **in** India brings the duty. Indian customers on a foreign server are the case to ask a lawyer about.
- Jammu and Kashmir: district orders from 2025-12-29 banned unapproved VPN use for two months, and police reported about 800 users (Access Now 2025 report). Such orders come back, check before travel.
- Measured: VPN sites show 3% to 7% anomalies, no sign of a national block. Tor 2,887 of 29,453, but 648 of 648 on AS9829. 65 shutdowns in 2025 (Access Now).

### Venezuela
- On 2025-01-09 operators blocked sites of at least 21 VPN services and, for two days, 33 public DNS servers (VE sin Filtro). On 2026-12-10 the same group still counted Proton VPN, NordVPN, Mullvad, Psiphon and Tor sites as blocked, while 47 other sites were freed during 2026. The main method is DNS.
- Measured: Proton VPN site 5,806 of 5,808 on AS8048 and 1 of 3,161 on AS11562. Psiphon 77 of 10,166 and Tor 107 of 12,183, so the tunnels pass.
- **Do:** this is a sales and support problem. Put downloads and subscription links on more than one domain, and give DNS over HTTPS instructions. See [subscriptions](../guides/clients/subscriptions.md).

### Ethiopia, Tanzania, Uganda, Iraq and Jordan
- **Ethiopia:** VPN sites show almost no anomalies now. The leaked vendor tickets still hold 53 cases from this country, one about Psiphon rules that blocked too much (USENIX Security 2026, files up to November 2024). The tool is in place, so keep a fallback.
- **Tanzania:** a notice of 2023-10-13 told VPN users to register by 2023-10-30. X has been blocked since May 2025. A High Court ruled against that block in late November 2026 (one news site). Telegram still showed 2,310 of 3,160 in our window.
- **Uganda:** OONI documented the shutdown of 2026-01-13 to 01-18. Now nearly no anomalies.
- **Iraq and Jordan:** Telegram tests went from 0 to 100% anomalies between 15 and 17 November 2026 (net4people 686). If your bot and support live on Telegram, have a second contact path before this happens to your customers.

## 4. Networks that filter without a state behind them

"VPN does not work" from a free country is usually one of these. RFC 9308 cites studies in which 3% to 5% of networks block all UDP. The studies are from 2016. We found no newer public measurement.

| Network | Typical rule | Choose |
|---|---|---|
| Hotel, café, train | Login page first. Often only TCP 80 and 443, and DNS forced to the local resolver | Finish the login page with the VPN **off**, then TLS on TCP 443 |
| Campus | Ports listed by the local IT team. Many allow IPsec 500 and 4500/udp and OpenVPN 1194/udp, others one TCP port | Ask IT for the list. IKEv2 or the campus VPN often pass by policy |
| Company | Proxy with its own certificate, VPN apps forbidden by contract | Do not bypass it. Ask the admin, or use a phone line for private traffic |
| Airline | Chat pass allows a few hosts, web pass allows TCP 443, long delay | TLS on TCP 443. Do not promise calls or games |
| Mobile carrier | Short UDP timers, shaping by app, IPv6-only with NAT64, small MTU | WireGuard keepalive of 25 s, MTU 1280, hostname instead of an IPv4 literal |
| Guest Wi-Fi with client isolation | Blocks between devices only | No change needed for internet VPN |

The rules and choices in this table are common network practice, not measurements. Order of tries for support:

1. Does a normal web page open with the VPN off? If not, finish the login page.
2. Same phone on mobile data. Works there means the Wi-Fi is the cause.
3. UDP on another port, 443 for example. Costs one config line.
4. TCP 443 with TLS: VLESS, Trojan, OpenVPN over TCP, or WireGuard inside a wrapper. TCP inside TCP gets slow on lossy links, so use it only where UDP fails.
5. Still dead: the network probably inspects TLS or allows named hosts only. Say so, and stop.

Small MTU shows as "connects, but pages hang". Test with `ping -D -s 1252 vpn.example.com` on macOS or `ping -M do -s 1252 vpn.example.com` on Linux, then go down. See [does UDP survive on this path](../guides/direct/hysteria2-tuic.md#1-does-udp-survive-on-this-path) for a UDP test and [WireGuard](../guides/direct/wireguard-amneziawg.md) for MTU.

Breaking the rules of a workplace or a school can cost the customer a job or a place. Do not advise it in support chats.

## 5. Streaming and bank sites that reject datacentre addresses

These sites look at who owns the address. A server in a datacentre is easy to spot, and no protocol change will fix it.

| Symptom | Cause | Honest answer |
|---|---|---|
| Streaming app says "VPN or proxy", Netflix code E106 | Address range is listed as hosting | Not guaranteed on any plan. Netflix also refuses VPN on its ad plan and for live events |
| Bank app refuses login or asks for a new check | Foreign or hosting address, or two countries in one hour | Exclude the bank from the tunnel. Never tell a customer to fight a bank's fraud check |
| Captcha on every site | Other users on the same address behaved badly | Fewer users per address, stop outgoing abuse, then ask for a new address |
| Site shows the wrong country | Old geolocation data for the range | Compare two or three databases, then ask the hoster or the database for a correction |
| Payment or shop account locked | Same as bank | Split tunnel. The shop decides, not you |

What you can do, in this order:

1. **Split tunnelling.** Send the bank and domestic sites outside the tunnel. Clients have per-app rules, and servers can ship rules in the subscription. See [routing and outbounds](../guides/direct/routing-and-outbounds.md).
2. **A second exit for chosen domains,** for example WARP as an outbound. It changes the address, it does not promise access.
3. **A clean address.** Check the reputation before you put users on it, and watch your own abuse mail. See [incident response](../guides/security/incident-response.md).
4. **Write it in the plan text.** "Streaming services may block this address at any time" saves refunds.

Avoid sellers of cheap "residential" traffic. The addresses often belong to people who never agreed, through infected devices or hidden SDKs. You would buy that liability.

## 6. Diagnostic procedure for any country

The goal is to separate four cases: your server is broken, the customer's device is wrong, one network blocks you, the country blocks you.

### Step 1: abroad control
Test the same address, port and config from a third country. If it fails there, stop, it is your server. Check the service, the firewall, the certificate date and the provider's status page.

### Step 2: two in-country vantage points
Use two networks of **different operators**, best one fixed line and one mobile. One failing point proves nothing about a country.

| Abroad | Operator A | Operator B | Conclusion |
|---|---|---|---|
| fails | any | any | Server or provider problem |
| works | fails | works | Network A, or a setting on that device |
| works | fails | fails | Likely a block of the address, the name or the protocol. Go to step 3 |
| works | works | works | Not a block. Look at the client, DNS, clock, quota |

### Step 3: what exactly is blocked
Change **one** thing at a time, and keep the rest.

```bash
HOST=vpn.example.com; IP=203.0.113.10; PORT=443
# 1. name: compare the local resolver with DNS over HTTPS
dig +short "$HOST"
curl -sS -m 10 -H 'accept: application/dns-json' "https://cloudflare-dns.com/dns-query?name=${HOST}&type=A"
# 2. address: does TCP open at all
nc -vz -w 5 "$IP" "$PORT"
# 3. server name: same address, your name, then a neutral name
curl -sS -m 10 -o /dev/null -w 'own name   %{http_code} tls=%{time_appconnect}\n' --resolve "${HOST}:${PORT}:${IP}" "https://${HOST}:${PORT}/"
curl -skS -m 10 -o /dev/null -w 'other name %{http_code} tls=%{time_appconnect}\n' --resolve "example.com:${PORT}:${IP}" "https://example.com:${PORT}/"
# 4. data: a handshake is not enough, move a few megabytes
curl -sS -m 30 -o /dev/null -w 'bytes=%{size_download} speed=%{speed_download}\n' "https://${HOST}:${PORT}/test-5mb.bin"
```

| Result | Reading |
|---|---|
| Local DNS lies, DoH is right | DNS block. New domain or DoH helps |
| TCP fails in-country, opens abroad | Address or port block. New port first, then new address |
| TCP opens, own name fails, other name passes | Server name filter |
| Handshake passes, data stops after some kilobytes or seconds | Throttle or DPI on the flow |
| TCP is fine, every UDP port is dead | UDP filter. Use TCP |
| All pass, only the VPN protocol fails | Protocol signature. Change the transport |

Then the flow in [my IP got blocked](../guides/direct/README.md#my-ip-got-blocked-flow) says what to change. The measurement mistakes in [Iran filtering, section 5](iran-filtering.md) apply everywhere.

### Step 4: public data

```bash
# OONI: how did Psiphon do per network in one country? Read-only, no key.
curl -sS -m 60 "https://api.ooni.io/api/v1/aggregation?probe_cc=TR&test_name=psiphon&since=2026-12-01&until=2026-12-16&axis_x=probe_asn" \
  | python3 -c 'import sys,json
for r in sorted(json.load(sys.stdin)["result"],key=lambda r:-r["measurement_count"])[:10]:
    print(r["probe_asn"], r["anomaly_count"]+r["confirmed_count"], "of", r["measurement_count"])'
```

Always run the same query for a control country, such as `probe_cc=DE`, before you read the number.

| Source | Can prove | Cannot prove |
|---|---|---|
| **OONI** | That a site, messenger, Psiphon or Tor fails on named networks, over time | Anything about **your** server. Custom tests are published, so testing your hidden address tells everybody about it |
| **RIPE Atlas** | Ping, traceroute over ICMP, UDP or TCP, DNS answers, a TLS handshake to any port with a chosen name | Throughput, or that a VPN protocol works. HTTP tests reach only Atlas anchors |
| **Customer's phone** | The real result, on the real network | The cause, without a control |
| **Rented server in the country** | Address and route blocks, long tests | Home and mobile filtering. Datacentres are often filtered less, or differently |
| **Blocklist sites and VPN blogs** | A first hint | Anything. Most do not publish a method |

RIPE Atlas needs credits. A new account can claim 50,000 once. A TLS test costs 10 per result, a default traceroute 30, and one-off tests cost double. Coverage is very uneven. Connected probes on 2026-12-16: India 168, Turkey 78, Venezuela 42, Belarus 37, Saudi Arabia 22, UAE 21, Pakistan 16, Egypt 6, Oman 2, Myanmar 1, Turkmenistan 0. Most sit with technical people on fixed lines, so they miss mobile filtering.

**Risk for helpers.** In Myanmar, Turkmenistan, Belarus or Egypt a measuring app or VPN app on a phone can bring trouble. Tell helpers this before they start, keep no names, and take no for an answer.

### Step 5: write it down
Date and hour in UTC, operator and AS number, connection type, address, port, protocol, what passed, what failed, and the control result. Two such lines from different days are worth more than ten chat messages.

## 7. Age checks, site blocking and logging rules in Western countries

None of the countries below bans VPN use. The rules hit websites first. Some now reach VPN providers.

| Place | What happened | Effect on a VPN operator | Date |
|---|---|---|---|
| **UK** | Age checks for adult sites since 25 July 2025. Proton reported more than 1,400% more sign-ups in the UK. Ofcom data: daily users of VPN apps doubled to about 1.5 million, then fell to about 1 million by the end of September | A short peak. Do not size servers on the first week | 2025 |
| **UK** | The government's answer of July 2026 says it will **not** ban or age-gate VPNs. Platforms must act against under-16s who go around checks. It will ask VPN providers to take part voluntarily. Rules expected spring 2027 | No duty yet. Watch the voluntary talks | 2026-08-19 |
| **USA, Utah** | SB 73 in force since 2026-05-06: a person in Utah counts as in Utah even behind a VPN, and covered sites may not explain how to use one. A federal judge stopped the location part on 2026-09-24 for now. The ban on instructions was not part of that case | The law covers adult sites, not VPN firms. Do not write "get around the age check" in your marketing | 2026-10-06 |
| **USA, Wisconsin and Michigan** | Wisconsin dropped its VPN text in February 2026, then the bill was vetoed. Michigan bills were not law at our check **(verify)** | None today | 2026 |
| **EU** | Draft children's rules, COM(2026) 681 of 2026-09-17. Its text does not contain the word VPN. It has general rules against going around the duties | None today | 2026-09-17 |
| **EU** | Data retention: several member states want VPN providers included. The Parliament's research service wrote in July 2026 that a proposal was still to come | Nothing to keep yet. Follow it if you host in the EU | 2026-07 |
| **France** | Paris court told five VPN firms to block 203 sports piracy domains in May 2025. More orders followed, the latest known on 2026-07-17 against Proton, CyberGhost and ExpressVPN, valid until May 2027. The EU Court of Justice protected VPN firms from liability in one copyright case shortly before (TorrentFreak) | Named providers must block listed domains in France. A small provider can be named too | 2026-07-17 |
| **Spain** | Córdoba commercial court ordered NordVPN and Proton VPN to make listed addresses unreachable, without hearing them first (LaLiga note, February 2026). Both said they had not been notified | Same. Keep a legal contact address that somebody reads | 2026-02 |
| **Denmark** | The culture ministry removed the VPN part of a piracy bill after protest | None. It may come back in other words | 2025-12-15 |
| **Australia** | Minimum age of 16 for social media since 2025-12-10. The regulator expects platforms to look for VPN use. In its first survey 7.4% of children said they used a VPN to get around it | Duty is on platforms. Your addresses may be blocked by them | 2026-11-06 |

Practical points:

- New laws send a wave of people who never used a VPN. Prepare a one-page setup text and watch support load, not only bandwidth.
- Sites under these laws start to block datacentre ranges. Section 5 applies.
- Do not collect ages or identity papers because a blog says so. Collect data only when a law that applies to you asks for it, because you must then protect it.
- Keep a short written answer for court or police mail: who reads it, what data exists, how long. See [incident response](../guides/security/incident-response.md).

## 8. Choosing a setup when you know little

| Situation | First choice | Second path to keep ready |
|---|---|---|
| Free country, home line | WireGuard | OpenVPN or VLESS on TCP 443 |
| Free country, travel and hotels | WireGuard with a TCP 443 method in the same app | IKEv2, built into phones |
| Websites blocked, tunnels pass (Venezuela, UAE) | WireGuard or Hysteria2 | Second domain for sales and subscriptions |
| Named brands blocked (Turkey) | Own server and own domain | Spare address at another provider |
| Protocols blocked (Pakistan, Egypt, Myanmar) | [VLESS Reality](../guides/direct/vless-reality.md) or a TLS method on TCP 443 | [AmneziaWG](../guides/direct/wireguard-amneziawg.md), [XHTTP or WebSocket through a CDN](../guides/direct/xhttp-ws-grpc-cdn.md) |
| Addresses die by traffic (Turkmenistan, partly Myanmar) | Many addresses, few users on each | [Psiphon, Snowflake and similar tools](../guides/direct/censorship-tools.md) |
| Elections, protests, exams | Both paths installed days before | Offline contact list. A full shutdown stops every protocol |

The protocol choices follow from the measured blocks above. They are advice, not test results from each country.

## 9. Sources

Opened or queried by us on 2026-12-16 unless marked.

- OONI: [API](https://api.ooni.io/), [Uganda finding, 2026-01-23](https://explorer.ooni.org/findings/352623460000), [`openvpn` test specification](https://github.com/ooni/spec/blob/master/nettests/ts-040-openvpn.md)
- Access Now: [KeepItOn report for 2025, 2026-03-31](https://www.accessnow.org/wp-content/uploads/2026/03/KeepItOn-Internet-Shutdowns-2025-Annual-Report.pdf) (313 shutdowns in 52 countries)
- Turkey: [İFÖD EngelliWeb 2025, VPN chapter](https://ifade.org.tr/en/reports/engelliweb-2025/11-vpn-blockings/)
- Pakistan: [Dawn, 2025-11-13](https://www.dawn.com/news/1954842), [PhoneWorld, updated 2026-01-05](https://www.phoneworld.com.pk/vpn-blocking-in-pakistan-intensifies/), [TechRadar, January 2026](https://www.techradar.com/vpn/vpn-privacy-security/pakistan-begins-blocking-unregistered-vpn-apps-and-this-popular-service-is-among-the-casualties), [net4people 510](https://github.com/net4people/bbs/issues/510), [Freedom House 2026](https://freedomhouse.org/country/pakistan/freedom-net/2026)
- UAE: [Gulf News, 2024-12-23](https://gulfnews.com/uae/government/uae-public-prosecution-warns-against-illegal-network-circumvention-fines-up-to-dh2-million-1.1734973476355), [Freedom House 2024](https://freedomhouse.org/country/united-arab-emirates/freedom-net/2024)
- Belarus: [Freedom House 2024](https://freedomhouse.org/country/belarus/freedom-net/2024), [2025](https://freedomhouse.org/country/belarus/freedom-net/2025)
- Turkmenistan: [net4people 523](https://github.com/net4people/bbs/issues/523), [273, the 2023 study](https://github.com/net4people/bbs/issues/273)
- Myanmar: [Allen & Gledhill, 2025-08-18](https://www.allenandgledhill.com/perspectives/articles/31052/mykh-cybersecurity-law-in-force-30-july-2025), [net4people 369](https://github.com/net4people/bbs/issues/369), [545](https://github.com/net4people/bbs/issues/545), [InterSecLab, September 2025](https://interseclab.org/research/the-internet-coup/)
- Exported DPI: [USENIX Security 2026 code analysis](https://www.usenix.org/conference/usenixsecurity26/presentation/ablove)
- Egypt: [SMEX, 2023-08-16](https://smex.org/what-is-dpi-technology-and-why-is-egypt-abusing-it-2/), [net4people 297](https://github.com/net4people/bbs/issues/297), [682](https://github.com/net4people/bbs/issues/682), [Freedom House 2025](https://freedomhouse.org/country/egypt/freedom-net/2025)
- India: [law firm summary of the CERT-In FAQ](https://www.lexology.com/library/detail.aspx?g=7cbb3567-38e8-44c8-a6a3-c491c5d564a2) (search extract only)
- Venezuela: [VE sin Filtro, 2025-01-09](https://vesinfiltro.org/noticias/2025-01-09_bloqueos/), [2026-12-10](https://vesinfiltro.org/noticias/2026-12-10-derechos-humanos-entorno-digital/)
- Iraq and Jordan: [net4people 686](https://github.com/net4people/bbs/issues/686)
- Networks: [RFC 9308, section 2](https://www.rfc-editor.org/rfc/rfc9308.html), [Netflix help on VPN](https://help.netflix.com/en/node/277)
- RIPE Atlas: [credits](https://atlas.ripe.net/docs/getting-started/credits.html), [measurement types](https://atlas.ripe.net/docs/getting-started/user-defined-measurements.html)
- UK: [government response, July 2026](https://www.gov.uk/government/consultations/growing-up-in-the-online-world-a-national-consultation/outcome/growing-up-in-the-online-world-government-response-july-2026), [The Register, 2025-07-28](https://www.theregister.com/2025/07/28/uk_vpn_demand_soars/), [MediaCat on Ofcom data](https://mediacat.uk/no-signs-online-safety-act-fuelling-dark-traffic/)
- Utah: [EFF, April 2026](https://www.eff.org/deeplinks/2026/04/utahs-new-law-regulating-vpns-goes-effect-next-week), [EFF, October 2026](https://www.eff.org/deeplinks/2026/10/court-agrees-eff-utahs-vpn-law-demands-technical-impossibility), [CyberInsider, 2026-10-06](https://cyberinsider.com/court-blocks-utah-vpn-rule-over-impossible-location-checks/)
- EU data retention: [EPRS briefing, July 2026](https://eprs.europarl.europa.eu/contents/publications/EPRS/2026/07/EPRS_BRI%282026%29789333.html)
- France: [TorrentFreak on the orders of 2026-07-17](https://torrentfreak.com/paris-court-kicks-off-new-football-season-with-multi-intermediary-piracy-blocking-orders/)
- Spain: [LaLiga note](https://www.laliga.com/en-US/news/information-note-on-the-precautionary-measures-granted-to-laliga-against-nordvpn-and-protonvpn). Denmark: [Copenhagen Post, 2025-12-16](https://cphpost.dk/2025-12-16/news/round-up/vpn-ban-dropped-from-bill/)
- Australia: [eSafety three-month report](https://www.esafety.gov.au/research/social-media-age-restrictions-evaluation/early-days-early-insights-three-months-report) (search extract only)

Numbers for Tanzania, Oman, Wisconsin and Michigan law come from secondary news and stay unconfirmed.

# Russian Entry Server to Foreign Exit: Cascade Runbook

Customers connect to a server in Russia (entry, "мост"). It sends Russian sites out directly and everything else to a server abroad (exit). Russian operators call this a cascade.

| | |
|---|---|
| Sources | [Xray docs](https://xtls.github.io/en/config/) and Xray v26.11.9 source, [Remnawave server routing](https://docs.rw/learn-en/server-routing), [bivlked cascade guide](https://github.com/bivlked/amneziawg-installer/blob/main/CASCADE.md), [Tenvpn/cascade-configs](https://github.com/Tenvpn/cascade-configs) (MIT, last push 2026-11-16, author tests with Xray 26.11.9) |
| Trust | Xray, Remnawave, AmneziaWG: `verified`, `official`. The two cascade repos: `community`, read before use |
| Checked | 2026-12-16. Configs below follow upstream fields but were not run by us on live servers: always run the `-test` step |
| Choose it when | customers' lines freeze or ban foreign addresses, Russian sites must see a Russian address, or exits must change without touching clients |
| Do not choose it when | the customers sit on a mobile whitelist (the entry is outside the list too), the owner cannot accept a contract with a Russian hoster, or a direct foreign server passes the 1 MB test on all their operators |
| Main risk | the entry is a single visible point, rented under real data, and hosters must refuse circumvention tools since 2026-06-26. Read [law and entry risks](../../references/russia-filtering.md#9-entry-servers-inside-russia) with the owner first |

Filter background: [references/russia-filtering.md](../../references/russia-filtering.md). General method of switching a live path: [README.md](README.md#4-universal-switch-procedure).

## 1. Which cascade

| Method | Russian sites direct | Sees user traffic on the entry | Exit change | Use for |
|---|---|---|---|---|
| A. Port forward (nftables, HAProxy, nginx) | no, all goes abroad | no | edit one rule | quick fix, test of a new entry |
| B. **Xray to Xray** | yes, by domain and address | yes, entry decrypts | outbound or balancer | default |
| C. Remnawave bridge profile | yes | yes | profile in the panel | you already run Remnawave |
| D. AmneziaWG to AmneziaWG | by address only | packets only | second tunnel | customers use Amnezia apps |
| E. SNI router on 443 | no by itself | no | map file | two or more services share 443 of one entry |

Method A keeps the look of the exit protocol on the border, and banks see a foreign address. Take B for paying customers.

Minimum per location: two entries at two hosters in two ASNs, two exits. One dead hoster account must not end the service.

## 2. Test before you build

On the candidate exit, for 15 minutes (extra open port, stop it afterwards):

```bash
mkdir -p /root/fz && cd /root/fz && head -c 20971520 /dev/urandom > 20m.bin
timeout 900 python3 -m http.server 8080 --directory /root/fz
```

On the candidate entry:

```bash
E=198.51.100.20
for i in 1 2 3; do curl -s -m 60 -o /dev/null -w '%{size_download} bytes %{speed_download} B/s\n' http://$E:8080/20m.bin; done
curl -s -m 10 -o /dev/null -w 'v6 %{http_code}\n' -6 https://ipv6.google.com/ ; ip -6 addr show scope global
```

| Result | Decision |
|---|---|
| 20,971,520 bytes three times | usable pair |
| stops near 14,000 to 34,000 bytes | frozen pair. Other exit provider, or IPv6 between them |
| nothing connects, works from abroad | exit address is banned or the hoster filters. Other address |

Repeat from the customers' side toward the entry with a phone on each operator. An entry that flies on MTS can be silent on T2.

## 3. Method B: Xray to Xray

Addresses in the example: entry `203.0.113.10` (`entry.example.com`), exit `198.51.100.20` (`exit.example.com`).

### 3.1 Install and values, both servers

Core install: [vless-reality.md, section 3](../direct/vless-reality.md#3-install-the-core-and-generate-the-values). From Russia GitHub can fail: download on the exit, copy with `scp`, compare the checksum. Then create, on each server its own set:

```bash
umask 077
xray uuid                 # exit: one for the entry. entry: one per customer
xray x25519               # PrivateKey stays here, Password (PublicKey) goes to the other side
openssl rand -hex 8       # shortId
openssl rand -hex 12      # XHTTP path, exit only
```

The exit's key and UUID are known to the entry only. Never put them in a customer's link.

### 3.2 Cover site with your own domain, both servers

Own domain, own page, own certificate on the same machine. A famous SNI on a hosting address is filtered by name on some subnets ([details](../../references/russia-filtering.md#33-tls-rules-on-443)). One community guide also says that Russian hosters stop servers for a foreign SNI such as `max.ru` **(verify)** with your hoster's rules.

DNS A record first, then nginx. `/etc/nginx/conf.d/cover.conf`, on the exit use `exit.example.com`:

```nginx
server {
    listen 80;
    server_name entry.example.com;
    location /.well-known/acme-challenge/ { root /var/www/cover; }
    location / { return 301 https://$host$request_uri; }
}
server {
    listen 127.0.0.1:8443 ssl http2;
    server_name entry.example.com;
    ssl_certificate     /etc/letsencrypt/live/entry.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/entry.example.com/privkey.pem;
    ssl_protocols TLSv1.3;
    root /var/www/cover;
}
```

Order: load only the first block, get the certificate with `certbot certonly --webroot -w /var/www/cover -d entry.example.com` (the operator accepts the Let's Encrypt terms), add the second block, then:

```bash
nginx -t && systemctl reload nginx
curl -sk --http2 -o /dev/null -w '%{http_code} %{http_version}\n' --resolve entry.example.com:8443:127.0.0.1 https://entry.example.com:8443/
```

Expect `200 2`. Add a certbot deploy hook with `systemctl reload nginx`, or the cover dies after 90 days and the service with it.

### 3.3 Exit, `/usr/local/etc/xray/config.json`

XHTTP on the border, so that many users share a few connections. `flow` stays empty with XHTTP.

```json
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "tag": "from-entry",
      "listen": "0.0.0.0",
      "port": 443,
      "protocol": "vless",
      "settings": {
        "clients": [{ "id": "REPLACE_ENTRY_UUID", "email": "entry-a" }],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "reality",
        "xhttpSettings": { "path": "/REPLACE_PATH", "mode": "auto" },
        "realitySettings": {
          "target": "127.0.0.1:8443",
          "serverNames": ["exit.example.com"],
          "privateKey": "REPLACE_EXIT_PRIVATE_KEY",
          "shortIds": ["REPLACE_EXIT_SHORT_ID"]
        }
      },
      "sniffing": { "enabled": true, "destOverride": ["http", "tls", "quic"], "routeOnly": true }
    }
  ],
  "outbounds": [
    { "tag": "direct", "protocol": "freedom" },
    { "tag": "block", "protocol": "blackhole" }
  ],
  "routing": {
    "domainStrategy": "IPIfNonMatch",
    "rules": [
      { "type": "field", "ip": ["geoip:private"], "outboundTag": "block" },
      { "type": "field", "domain": ["geosite:located-in-ru"], "outboundTag": "block" },
      { "type": "field", "ip": ["geoip:in-ru"], "outboundTag": "block" },
      { "type": "field", "protocol": ["bittorrent"], "outboundTag": "block" }
    ]
  }
}
```

The two Russian rules keep the exit address away from Russian services: anything Russian that slips past the entry is dropped here, not sent. Remove them if customers abroad use the same exit.

Exit firewall: 443 only from the entries and from your test host. An allow-list alone did not prevent a ban in one report, but it stops scanners. Add the rule with [firewall.md](../security/firewall.md), keep SSH open first.

### 3.4 Entry, `/usr/local/etc/xray/config.json`

```json
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "tag": "from-users",
      "listen": "0.0.0.0",
      "port": 443,
      "protocol": "vless",
      "settings": {
        "clients": [{ "id": "REPLACE_USER_UUID", "flow": "xtls-rprx-vision", "email": "user-1" }],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "raw",
        "security": "reality",
        "realitySettings": {
          "target": "127.0.0.1:8443",
          "serverNames": ["entry.example.com"],
          "privateKey": "REPLACE_ENTRY_PRIVATE_KEY",
          "shortIds": ["REPLACE_ENTRY_SHORT_ID"]
        }
      },
      "sniffing": { "enabled": true, "destOverride": ["http", "tls", "quic"], "routeOnly": true }
    }
  ],
  "outbounds": [
    {
      "tag": "to-exit-1",
      "protocol": "vless",
      "settings": {
        "vnext": [{ "address": "198.51.100.20", "port": 443, "users": [{ "id": "REPLACE_ENTRY_UUID", "encryption": "none" }] }]
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "reality",
        "xhttpSettings": { "path": "/REPLACE_PATH", "mode": "auto" },
        "realitySettings": {
          "serverName": "exit.example.com",
          "fingerprint": "firefox",
          "publicKey": "REPLACE_EXIT_PUBLIC_KEY",
          "shortId": "REPLACE_EXIT_SHORT_ID"
        }
      }
    },
    { "tag": "direct", "protocol": "freedom" },
    { "tag": "block", "protocol": "blackhole" }
  ],
  "routing": {
    "domainStrategy": "IPIfNonMatch",
    "rules": [
      { "type": "field", "ip": ["geoip:private"], "outboundTag": "block" },
      { "type": "field", "protocol": ["bittorrent"], "outboundTag": "block" },
      { "type": "field", "domain": ["geosite:blocked-in-ru"], "outboundTag": "to-exit-1" },
      { "type": "field", "domain": ["geosite:located-in-ru"], "outboundTag": "direct" },
      { "type": "field", "ip": ["geoip:in-ru"], "outboundTag": "direct" },
      { "type": "field", "inboundTag": ["from-users"], "outboundTag": "to-exit-1" }
    ]
  }
}
```

Notes:
- **Order decides.** Blocked names go out first, because some `.ru` sites are blocked as well. Russian names and addresses are direct. Everything else goes to the exit. A direct rule below the last rule never runs.
- `to-exit-1` is first in the list on purpose: traffic without a match goes abroad, not out of the entry.
- `publicKey` is the older name of `password`. v26.11.9 reads both.
- Without an `xmux` block Xray v26.11.9 opens 3 connections per destination. If the parallel handshake rule bites on this path, add `"xmux": { "maxConnections": 1 }` inside `xhttpSettings` of the outbound and compare the speed.
- If XHTTP fails on this pair and raw TCP works, use `"network": "raw"` on both ends and `"flow": "xtls-rprx-vision"` on both. Never add `mux` to Vision.

### 3.5 Apply, exit first

```bash
C=/usr/local/etc/xray/config.json
cp -a "$C" "$C.bak.$(date +%F-%H%M)"
xray run -test -config "$C" && systemctl restart xray && sleep 2 && systemctl is-active xray
ss -lntp | grep ':443 '
```

Impact: a restart cuts all connections of that server for a few seconds. Rollback: copy the `.bak` file back and restart. `failed to load code` in the test means the geo files are old: section 4.

### 3.6 Customer link

```text
vless://USER_UUID@203.0.113.10:443?type=tcp&encryption=none&security=reality&flow=xtls-rprx-vision&sni=entry.example.com&fp=firefox&pbk=ENTRY_PUBLIC_KEY&sid=ENTRY_SHORT_ID#entry-a
```

The inbound can live in 3x-ui, Marzban or any other Xray panel. Then add only the outbound and the rules in the panel's Xray settings: the panel rewrites a config file that you edit by hand.

### 3.7 Two exits, balanced

Add a second outbound `to-exit-2` with its own domain and keys. Replace the two `to-exit-1` targets in the rules with `"balancerTag": "exits"` and add:

```json
{
  "routing": {
    "balancers": [
      { "tag": "exits", "selector": ["to-exit-"], "strategy": { "type": "leastPing" }, "fallbackTag": "to-exit-1" }
    ]
  },
  "observatory": {
    "subjectSelector": ["to-exit-"],
    "probeUrl": "https://www.gstatic.com/generate_204",
    "probeInterval": "1m",
    "enableConcurrency": false
  }
}
```

**Trap:** this probe is tiny, so a frozen exit stays "healthy" and can even win. The observatory only checks that the probe comes back. Run the 100 KB test from section 7 from cron and take a failing exit out by hand or by script. Fixed intervals are also a pattern, so do not go below one minute.

## 4. Geo data for Russia

| Source | Licence, last push | Names | Size and use |
|---|---|---|---|
| Bundled with Xray ([XTLS/Xray-rules-dat](https://github.com/XTLS/Xray-rules-dat)) | daily build | `geosite:located-in-ru`, `geosite:blocked-in-ru`, `geosite:category-ru`, `geoip:in-ru` (alias `ru` in the lite file), `geoip:blacklist-ru` | geosite 7.7 MB, geoip lite 2.2 MB. **Start here** |
| [runetfreedom/russia-v2ray-rules-dat](https://github.com/runetfreedom/russia-v2ray-rules-dat) | GPL-3.0, 2026-12-16, every 6 hours | `geosite:ru-blocked`, `ru-blocked-all` (700,000 names, avoid), `ru-available-only-inside`, `geoip:ru-blocked`, `re-filter`, `ru-whitelist` | geosite **94 MB**. Too heavy for a 1 GB entry and for phones |
| `geosite-ru-only.dat` and `geoip-ru-only.dat` in the `release` branches of [russia-blocked-geosite](https://github.com/runetfreedom/russia-blocked-geosite) and [russia-blocked-geoip](https://github.com/runetfreedom/russia-blocked-geoip) | GPL-3.0, 2026-12-16 | the Russian lists only | 6.7 MB and 1.5 MB |
| [hydraponique/roscomvpn-geosite](https://github.com/hydraponique/roscomvpn-geosite), [-geoip](https://github.com/hydraponique/roscomvpn-geoip) | MIT, 2026-12-05; none, 2026-12-16 | `geosite:category-ru`, `geosite:whitelist`, `geosite:category-geoblock-ru`, `geoip:direct`, `geoip:whitelist` | 68 KB and 437 KB. Good for phones. Same names, other content |
| [itdoginfo/allow-domains](https://github.com/itdoginfo/allow-domains) | none, 2026-12-15 | lists per service, "Russia inside" and "Russia outside" | routers, sing-box, dnsmasq |
| [1andrevich/Re-filter-lists](https://github.com/1andrevich/Re-filter-lists) | MIT, 2026-12-13 | blocked names and addresses | source of several sets above |
| zapret-info/z-i | none, last push 2025-10-01 | register dump | stale, do not use |

Add a second set under its own name, so a core upgrade does not overwrite it:

```bash
cd /usr/local/share/xray
curl -fL -o geosite-rf.dat.new https://raw.githubusercontent.com/runetfreedom/russia-blocked-geosite/release/geosite-ru-only.dat
[ "$(stat -c %s geosite-rf.dat.new)" -gt 1000000 ] && mv geosite-rf.dat.new geosite-rf.dat
xray run -test -config /usr/local/etc/xray/config.json
```

Use as `ext:geosite-rf.dat:ru-blocked`. Upstream renames categories: keep the previous file for one day.

Russian services also use foreign address space, and foreign CDNs stand in Russia. Expect a few wrong decisions. Fix a single bank with one `domain:` rule above the others, not with a new list.

## 5. Method C: Remnawave bridge

Panel background: [remnawave.md](../panels/remnawave.md). The official guide builds this with two config profiles and a service user, and calls itself a demonstration.

1. **Exit profile.** Inbound `BRIDGE_IN` as in section 3.3 with `"clients": []`. The panel fills and clears this list itself. Assign the profile to the exit node and select the inbound.
2. **Internal squad** `Bridge` with that inbound only.
3. **Service user** `bridge_user`: data limit 0, expiry far in the future, squad `Bridge`. Copy its VLESS UUID from More Actions, Detailed Info.
4. **Entry profile.** Your public inbound plus the outbound and the rules of section 3.4, with the UUID of step 3. Assign it to the entry node.
5. **Host** for customers: the entry's address and SNI. Do not publish a host for `BRIDGE_IN`.

| Point | Why |
|---|---|
| The guide's example uses Shadowsocks on port 9999 between the nodes | its first packet is recognisable on the border. Use VLESS with REALITY instead |
| A wrong profile restarts the core on every node that uses it | make a copy of the profile, assign it to one node, test, then move the rest. Rollback: assign the old profile |
| Geo names are read by the node's core | a name that the node's files lack stops the core. Check `docker logs remnanode` after the change |
| The node port must be open to the panel only | entry nodes inside Russia may lose the panel on a bad day. Users keep working on the last config **(verify)** for your version |

## 6. Method D: AmneziaWG in two hops

Entry: `awg0` for customers, `awg1` to the exit. Russian addresses leave directly. Install and parameter rules: [wireguard-amneziawg.md](../direct/wireguard-amneziawg.md#3-amneziawg-install). Use your own random numbers, one set per interface. Both ends of one interface need the same `S*` and `H*` and the same protocol generation.

Plain WireGuard between the servers is not enough: that leg crosses the border too.

Exit, `/etc/amnezia/amneziawg/awg0.conf`. Replace `eth0` with the device of `ip route show default`:

```ini
[Interface]
Address = 10.66.0.1/30
ListenPort = 41231
PrivateKey = REPLACE_EXIT_PRIVATE
MTU = 1420
Jc = 5
Jmin = 12
Jmax = 74
S1 = 63
S2 = 91
H1 = REPLACE_H1
H2 = REPLACE_H2
H3 = REPLACE_H3
H4 = REPLACE_H4
PostUp = sysctl -w net.ipv4.ip_forward=1
PostUp = iptables -I FORWARD -i %i -o eth0 -j ACCEPT; iptables -I FORWARD -i eth0 -o %i -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
PostUp = iptables -t nat -A POSTROUTING -s 10.66.0.0/30 -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i %i -o eth0 -j ACCEPT; iptables -D FORWARD -i eth0 -o %i -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
PostDown = iptables -t nat -D POSTROUTING -s 10.66.0.0/30 -o eth0 -j MASQUERADE

[Peer]
PublicKey = REPLACE_ENTRY_AWG1_PUBLIC
AllowedIPs = 10.66.0.2/32
```

With a second address on the exit, replace the MASQUERADE target by `-j SNAT --to-source 198.51.100.21`. Then the address that Russia sees and the address that sites see are different.

Entry, `/etc/amnezia/amneziawg/awg1.conf`:

```ini
[Interface]
Address = 10.66.0.2/30
PrivateKey = REPLACE_ENTRY_AWG1_PRIVATE
Table = off
MTU = 1420
Jc = 5
Jmin = 12
Jmax = 74
S1 = 63
S2 = 91
H1 = REPLACE_H1
H2 = REPLACE_H2
H3 = REPLACE_H3
H4 = REPLACE_H4
PostUp = sysctl -w net.ipv4.conf.%i.rp_filter=2
PostUp = ip route replace default dev %i table 200; ip route replace unreachable default metric 1000 table 200; ip rule add fwmark 0x200 table 200 priority 200
PostDown = ip rule del fwmark 0x200 table 200 priority 200

[Peer]
PublicKey = REPLACE_EXIT_PUBLIC
Endpoint = 198.51.100.20:41231
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
```

`Table = off` is essential. Without it `awg-quick` moves the default route of the entry into the tunnel and your SSH session is gone. The `unreachable` route is the kill switch: if the tunnel is down, foreign traffic stops and does not leave from the Russian address.

Customer interface `awg0.conf` on the entry: `Address = 10.8.1.1/24`, its own port, keys and parameters, `MTU = 1380`, one `[Peer]` per device. Customers also get `MTU = 1380`.

Routing decision on the entry, `/etc/nftables-cascade.nft`:

```nft
table ip cascade {
  set ru4 { type ipv4_addr; flags interval; auto-merge; }
  chain pre {
    type filter hook prerouting priority mangle; policy accept;
    iifname "awg0" ip daddr != @ru4 meta mark set 0x200
  }
  chain post {
    type nat hook postrouting priority srcnat; policy accept;
    ip saddr 10.8.1.0/24 oifname "awg1" masquerade
    ip saddr 10.8.1.0/24 oifname "eth0" masquerade
  }
  chain mss {
    type filter hook forward priority mangle; policy accept;
    tcp flags syn tcp option maxseg size set rt mtu
  }
}
```

`/usr/local/sbin/cascade-load`, run at boot and once a week:

```bash
#!/usr/bin/env bash
set -euo pipefail
D=/var/lib/cascade; mkdir -p "$D"
URL=https://raw.githubusercontent.com/hydraponique/roscomvpn-geoip/release/text/direct.txt
if curl -fsSL -m 60 -o "$D/ru.new" "$URL"; then
  grep -Eo '^[0-9]{1,3}(\.[0-9]{1,3}){3}/[0-9]{1,2}' "$D/ru.new" | sort -u > "$D/ru.ok" || true
  [ "$(wc -l < "$D/ru.ok")" -gt 5000 ] && mv "$D/ru.ok" "$D/ru.txt"
fi
[ -s "$D/ru.txt" ] || { echo "no Russian list, nothing changed" >&2; exit 1; }
{
  echo "table ip cascade"
  echo "delete table ip cascade"
  cat /etc/nftables-cascade.nft
  echo "add element ip cascade ru4 { $(paste -sd, "$D/ru.txt") }"
} > "$D/load.nft"
nft -c -f "$D/load.nft" && nft -f "$D/load.nft"
```

The table is replaced in one transaction, and a short or broken download keeps the old list. The list is `community` and IPv4 only. Give customers no IPv6 address, or IPv6 will leave unfiltered or leak. If the host firewall has a FORWARD policy of drop, allow `awg0` to `awg1` and `awg0` to `eth0`.

```bash
chmod 700 /usr/local/sbin/cascade-load
systemctl enable --now awg-quick@awg1 && /usr/local/sbin/cascade-load && systemctl enable --now awg-quick@awg0
awg show awg1 latest-handshakes
ip route get 1.1.1.1 mark 0x200                  # must say dev awg1
nft get element ip cascade ru4 '{ 77.88.8.8 }'    # a Russian address must be in the set
```

Boot order matters: give `cascade-load` a systemd unit with `Before=awg-quick@awg0.service`, or the first seconds after a reboot send everything out directly.

Rollback: `systemctl disable --now awg-quick@awg1; nft delete table ip cascade`. Customers then have no NAT and no internet, so first move them to another server.

Ready-made alternatives: [AWG-Router and Amnezia-Web-Panel](../panels/russian-ecosystem.md#3-amneziawg-panels-and-installers) do the same with a web page.

## 7. Methods A and E: forwarding and SNI routing

**A.** Use [dnat.md](dnat.md) as written: entry = relay, exit = exit. Differences in Russia:
- the exit address takes all traffic from one Russian address. Keep a spare exit ready;
- for UDP (AmneziaWG, Hysteria 2) forward UDP as well, with a static port;
- Russian sites need split routing on the client, because the entry cannot see names.

**E.** One entry, port 443, the name decides. TLS is not opened here. nginx with the stream module:

```nginx
stream {
    map $ssl_preread_server_name $up {
        exit.example.com   198.51.100.20:443;   # passed through to the exit
        entry.example.com  127.0.0.1:4443;      # local Xray inbound
        default            127.0.0.1:8443;      # cover site, also for scanners
    }
    server {
        listen 443;
        ssl_preread on;
        preread_timeout 5s;
        proxy_connect_timeout 5s;
        proxy_timeout 1h;
        proxy_pass $up;
    }
}
```

HAProxy form:

```text
frontend tls443
    bind :443
    mode tcp
    timeout client 1h
    tcp-request inspect-delay 5s
    tcp-request content accept if { req_ssl_hello_type 1 }
    use_backend to_exit if { req_ssl_sni -i exit.example.com }
    use_backend local   if { req_ssl_sni -i entry.example.com }
    default_backend cover
backend to_exit
    mode tcp
    timeout connect 5s
    timeout server 1h
    server e1 198.51.100.20:443 check inter 10s fall 3 rise 2
backend local
    mode tcp
    timeout connect 5s
    timeout server 1h
    server x 127.0.0.1:4443
backend cover
    mode tcp
    timeout connect 5s
    timeout server 1h
    server c 127.0.0.1:8443
```

Move the Xray inbound to `127.0.0.1:4443` first. In the pass-through case DNS of `exit.example.com` for a watcher should match the entry: publish the entry address for that name, or the name and the address disagree. Client addresses are lost behind the router: see the PROXY protocol notes in [tunnels.md, section 18](../../references/tunnels.md#18-sharing-port-443-between-services-sni-router).

## 8. Test the result

From a client on a real Russian line, VPN on:

| Check | Expect |
|---|---|
| `curl -4 https://ifconfig.co` | exit address |
| `https://yandex.ru/internet` | entry address |
| download of 20 MB from a foreign test file | no stop near 16 KB |
| a blocked site and a `.ru` bank page | both open |
| the same on a second operator | same |

From the entry:

```bash
curl -s -m 15 -o /dev/null -w 'cover %{http_code}\n' --resolve exit.example.com:443:198.51.100.20 https://exit.example.com/
journalctl -u xray --since -5min --no-pager | grep -iE 'fail|reject|timeout' | tail
```

Health probe that sees the freeze. Run it on a monitoring client that has a local SOCKS inbound through each entry. Put a random 100 KB file on your own site abroad:

```bash
URL=https://files.example.com/100k.bin; WANT=102400
for P in 10801 10802; do
  G=$(curl -s -m 15 -x socks5h://127.0.0.1:$P -o /dev/null -w '%{size_download}' "$URL" || true)
  [ "$G" = "$WANT" ] && echo "port $P ok" || echo "port $P FROZEN OR DOWN ($G bytes)"
done
```

## 9. Daily work

| Event | Do |
|---|---|
| Exit banned from the entry | point the outbound to the next exit, or to the IPv6 address of the same one (`"address": "2001:db8::20"`, no brackets, inbound `listen` set to `::`). Clients notice nothing |
| Entry banned or account closed | customers need the second entry in their subscription already. DNS cannot fix it quickly |
| Entry works on one operator only | keep it for that operator, add an entry at another hoster |
| Upgrade | exit first, one server at a time, `xray run -test` before the restart |
| Backup | both configs, keys, certificates and nft files, encrypted, **outside Russia**. See [backup.md](../server/backup.md) |

Logs on the entry: keep `loglevel` at `warning` and the access log off. The entry knows the customers' addresses. Data that does not exist cannot be asked for or stolen. A lawyer decides which retention duties apply to the owner.

## 10. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Client connects, Russian sites open, foreign ones do not | entry to exit is dead or frozen | section 2 from the entry | other exit, IPv6 leg |
| Foreign sites open, bank sees a foreign address | direct rules below the catch-all, or `routeOnly` sniffing off | rule order | Russian rules above `from-users` |
| Bank says VPN although the address is Russian | the app sees the tunnel interface on the phone | browser on the same phone | exclude the app, [playbook](../clients/support-playbook-ru.md) |
| Blocked site does not open, other foreign ones do | its name is in the Russian list and leaves directly | access log for one test user | move `blocked-in-ru` up, or a single `domain:` rule |
| `failed to load code` at start | category missing in the geo file | file date and size | section 4 |
| Everything breaks for 1 to 10 minutes, then works | parallel handshakes | number of connections: `ss -tn state established dst 198.51.100.20 \| wc -l` | `xmux`, fewer probes |
| Entry is fine in a browser, all clients fail after an upgrade | old clients without X25519MLKEM768 | [vless-reality.md](../direct/vless-reality.md#10-troubleshooting) | update the apps |
| AmneziaWG: small pages open, large hang | MTU | client 1380, then 1280 | keep the working value |
| AmneziaWG: nothing after a reboot | nft table or `awg1` came up after `awg0` | `nft list table ip cascade` | unit order |
| SSH to the entry lost after `awg-quick up` | `Table = off` missing | provider console | `awg-quick down awg1` |

## 11. Rollback of the whole cascade

1. Publish the old direct server again in the subscription and wait until clients have updated.
2. Arm a timer before you touch a live entry: `systemd-run --on-active=10min --unit=undo-cascade /root/undo.sh`.
3. Restore the `.bak` config, restart, test with one account, stop the timer.
4. Keep the exit and its address unused for a week before you use it for something else. Its keys stay secret, or rotate them.

Impact: customers who do not update the subscription lose service until they do.

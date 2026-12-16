# VLESS + REALITY

**Source:** https://github.com/XTLS/Xray-core, https://github.com/XTLS/REALITY, docs at https://xtls.github.io
**Trust:** `verified`, `official`. **Licence:** MPL-2.0 (both repos).
**Upstream activity:** Xray-core v26.11.9 (2026-11-09), checked 2026-12-16 from its source and docs.
**One line:** a TLS 1.3 look-alike that borrows the handshake of a real site, so the server needs no domain and no certificate.

- **Choose it** as the first direct method on a clean foreign IP.
- **Do not choose it** behind a CDN. REALITY must terminate on your own server, so the DNS record must be DNS-only. For a CDN use [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md).
- Existing baseline for panels: [../../references/panels.md](../../references/panels.md#6-reality-inbound-baseline).

## 1. Facts

| Item | Value |
|---|---|
| Transports that accept REALITY | RAW (`tcp`), XHTTP, gRPC. Not WebSocket, HTTPUpgrade or mKCP |
| Flow | `xtls-rprx-vision` on RAW only. Empty on XHTTP and gRPC |
| Port | 443. Another port is a visible difference from the real site |
| Server secret | `privateKey`. Never leaves the server |
| Client values | address, port, UUID, `sni`, `pbk`, `sid`, `fp`, optional `spx`, `pqv` |
| Config (official install script) | `/usr/local/etc/xray/config.json`, service `xray` |
| Config (3x-ui) | generated from the panel, see [../panels/3x-ui.md](../panels/3x-ui.md) |
| Logs | `journalctl -u xray` |

New names in the docs and the old names most panels still write. Xray v26.11.9 accepts both. Use the old ones if any core in the fleet is old.

| Old | New |
|---|---|
| `clients` | `users` |
| `network` | `method` |
| `tcp` | `raw` |
| `dest` | `target` |
| `publicKey` (client) | `password` |

## 2. Vision over TCP or XHTTP

| | Vision on TCP | XHTTP |
|---|---|---|
| Speed for one big download | Best | Slightly lower |
| Many short connections | One TCP connection each | Multiplexed, fewer handshakes |
| Looks like | Browser TLS 1.3 to one site | HTTP/2 to one site |
| Client support | Wide | Needs a recent Xray core. Official sing-box has no XHTTP; Hiddify's fork lists it |
| When to pick | Default | When Vision connections are reset on one carrier but the IP is alive |

Run both on two ports or two servers, and let the customer's carrier decide. Do not enable `mux` with Vision.

## 3. Install the core and generate the values

Skip the install when a panel manages Xray. Read the script before you run it, and pin the version:

```bash
curl -fsSL -o install-release.sh https://raw.githubusercontent.com/XTLS/Xray-install/main/install-release.sh
less install-release.sh
bash install-release.sh install --version v26.11.9
```

Upgrading a server whose SSH session itself passes through Xray: add `--manually-restart-later`, or the script is cut off half way. Rollback of a core upgrade: run the same command with the previous version.

Run on the server. Do not paste the private key into a chat or ticket.

```bash
xray uuid
xray x25519                    # prints PrivateKey, Password (PublicKey), Hash32
openssl rand -hex 8            # shortId, 16 hex characters
```

Lost the public key? Derive it again: `xray x25519 -i "$PRIVATE_KEY"`.

`shortIds` rules: hexadecimal, even number of characters, at most 16. An empty string `""` in the list allows clients without a short ID, so leave it out.

## 4. Choose the target (dest) and SNI

Requirements: foreign site, TLS 1.3, HTTP/2, X25519MLKEM768 key exchange, no redirect to another host, reachable from the exit server, and not on a CDN.

```bash
xray tls ping www.example.org
curl -sI --http2 --max-time 8 https://www.example.org/ | head -5
```

Read the `tls ping` output with SNI: TLS version must be 1.3, `TLS Post-Quantum key exchange` should be `true`, and the allowed domains must contain the SNI you will use.

Why post-quantum matters: the REALITY library in v26.11.9 refuses a Client Hello that does not offer X25519MLKEM768 ahead of X25519, and sends it to the target as a stranger. Old clients therefore fail after a server upgrade.

| Good target | Bad target |
|---|---|
| A normal site in the same ASN or the same datacentre as the server | A famous brand whose addresses are known to be elsewhere |
| TLS 1.3 + H2, stable, small traffic | A site behind Cloudflare: your server becomes a free port forwarder to that CDN |
| A domain nobody blocks in Iran | `.ir`, `.ru`, `.cn` names, or names containing apple, icloud, microsoft: Xray itself warns these raise the chance of an IP block |
| Certificate covers the exact SNI | A name that only redirects |

To find neighbours use [RealiTLScanner](https://github.com/XTLS/RealiTLScanner) (MPL-2.0, v0.2.3, 2026-05-30). Its README says to run it on your own computer, because scanning from the VPS can get the VPS flagged.

```bash
./RealiTLScanner -addr 203.0.113.10 -port 443 -thread 5 -timeout 5 -out out.csv
```

Test the SNI from Iran too. If `https://www.example.org` itself does not open on the customer's carrier, do not use it.

## 5. Server config: RAW + Vision

```json
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "tag": "reality-vision",
      "listen": "0.0.0.0",
      "port": 443,
      "protocol": "vless",
      "settings": {
        "clients": [
          { "id": "REPLACE_UUID", "flow": "xtls-rprx-vision", "email": "user-1" }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "www.example.org:443",
          "serverNames": ["www.example.org"],
          "privateKey": "REPLACE_PRIVATE_KEY",
          "shortIds": ["REPLACE_SHORT_ID"]
        }
      },
      "sniffing": { "enabled": true, "destOverride": ["http", "tls", "quic"], "routeOnly": true }
    }
  ],
  "outbounds": [
    { "tag": "direct", "protocol": "freedom" },
    { "tag": "block", "protocol": "blackhole" }
  ]
}
```

Add the routing rules from [routing-and-outbounds.md](routing-and-outbounds.md) before customers use it.

## 6. Server config: XHTTP

Change only these parts. `flow` must be empty.

```json
{
  "streamSettings": {
    "network": "xhttp",
    "security": "reality",
    "xhttpSettings": { "path": "/REPLACE_RANDOM_PATH", "mode": "auto" },
    "realitySettings": {
      "dest": "www.example.org:443",
      "serverNames": ["www.example.org"],
      "privateKey": "REPLACE_PRIVATE_KEY",
      "shortIds": ["REPLACE_SHORT_ID"]
    }
  }
}
```

In `auto`, a REALITY client uses `stream-one`. Do not set `host` on the server.

## 7. Apply and check

```bash
cp -a /usr/local/etc/xray/config.json /usr/local/etc/xray/config.json.bak.$(date +%F-%H%M)
xray run -test -config /usr/local/etc/xray/config.json
systemctl restart xray && systemctl --no-pager status xray | head -5
ss -lntp | grep ':443 '
```

Impact: a restart drops every connection on this server for a few seconds. Rollback: copy the `.bak` file back and restart.

## 8. Client link

```text
vless://UUID@203.0.113.10:443?type=tcp&encryption=none&security=reality&flow=xtls-rprx-vision&sni=www.example.org&fp=chrome&pbk=PUBLIC_KEY&sid=SHORT_ID&spx=%2F#exit-de
vless://UUID@203.0.113.10:443?type=xhttp&encryption=none&security=reality&sni=www.example.org&fp=chrome&pbk=PUBLIC_KEY&sid=SHORT_ID&path=%2FRANDOM_PATH&mode=auto#exit-de-xhttp
```

- Every value is URL-encoded. `fp` is mandatory for REALITY.
- Use `fp=chrome` or `fp=firefox`. In Russia test `firefox` first, and prefer your own domain as the target over a famous one: [russia-filtering.md](../../references/russia-filtering.md). Upstream guarantees only chrome, firefox and safari; `randomized` can fail against a new server (XTLS/Xray-core issue 6714).
- `pbk` is the public key. If a client says `invalid "password"`, the value is cut or is not a key (the new name of `publicKey` is `password`).

## 9. Verify

1. Fallback test from any host. It proves that port, process and target work, without a client:

   ```bash
   curl -s -o /dev/null -w '%{http_code} %{ssl_verify_result}\n' --max-time 10 \
     --resolve www.example.org:443:203.0.113.10 https://www.example.org/
   ```

   Any HTTP code with verify result `0` is a pass: the real site answered through your server. A timeout is a port or path problem.
2. Client test: connect, open `https://www.gstatic.com/generate_204`, then download a file of at least 20 MB.
3. Exit address: the client must see the server's IP on an IP echo site.
4. Repeat step 2 from the carrier of the complaining customer.

## 10. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Client log: received real certificate, potential MITM or redirection | Handshake was not accepted, the server forwarded the client to the target | Compare `pbk`, `sid`, `sni`; server clock if `maxTimeDiff` is set | Send the link again from the panel, never typed by hand |
| All old apps fail after a server core upgrade, new apps work | Client Hello without X25519MLKEM768 | Client core version, `fp` value | Update the app, set `fp=chrome`. Rollback: previous core |
| Only `randomized` users fail | Random fingerprint without the key share | `fp` in the link | `fp=chrome` |
| Connects, no data, only with Vision | `flow` missing on one side | Client and server `flow` | Same flow on both |
| Connects, sites open slowly or not at all | Target or DNS slow on the exit | `curl` from the exit itself | Fix the exit, see [routing-and-outbounds.md](routing-and-outbounds.md) |
| Xray does not start: empty `serverNames`, `privateKey` or `shortIds` | Panel saved a partial inbound | `xray run -test` | Fill the named field |
| Xray does not start: `please fill in a valid value for "target"` | `dest` without a port | Config | `host:443` |
| Client does not start: empty `password` | Public key missing in a new client core | Link has `pbk` | Export the link again |
| Fallback test shows a certificate error | SNI not in the target's certificate | `xray tls ping` | Pick an SNI from its allowed domains |
| Server traffic grows with no users | Target is on a CDN and scanners use you as a forwarder | `tcpdump`, access log | Change target |
| Works on fixed line, reset on one mobile carrier | Carrier DPI | Capture on the server while the customer connects | Other SNI, then XHTTP, then CDN method |
| Dead on every carrier in Iran, alive abroad | IP blocked | [README flow](README.md#my-ip-got-blocked-flow) | Follow that flow |
| Xray does not start: `The feature "allowInsecure" has been removed` | TLS option removed, usually in another inbound or outbound | Config | Use a real certificate or `pinnedPeerCertSha256`, see [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md) |
| `permission denied` on a file after an upgrade | The official installer now runs the service as user `xray`, not `nobody` | `ls -l /usr/local/etc/xray` | Owner `root:xray`, mode 0640 for JSON, read access for certificates |

## 11. Options that are rarely needed

- `maxTimeDiff` (ms): rejects clients with a wrong clock. Leave it unset for consumer phones.
- `limitFallbackUpload`, `limitFallbackDownload`: slow down strangers. Upstream warns that the limit itself can be a fingerprint.
- `mldsa65Seed` and `mldsa65Verify`: extra post-quantum signature. The target certificate chain must be larger than 3500 bytes.
- VLESS Encryption (`xray vlessenc`): encrypts VLESS itself. Useful when there is no TLS or REALITY around it, and needs a new core on both sides.

## 12. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- Short IDs, keys and paths do not protect against an address block. Rotation of IPs and low user count per IP do.
- Direct REALITY from an in-country datacentre server at high volume has led to destination blocks lasting hours. See [../../references/iran-filtering.md](../../references/iran-filtering.md). Customer devices at home are a different case.
- Behind a relay, keep REALITY end to end: the relay forwards raw TCP and the link only changes its address. See [../../references/tunnels.md](../../references/tunnels.md#6-dnat-relay-mode-nftables).

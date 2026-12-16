# Serverless panels: Cloudflare Workers and Pages

**Source:** https://github.com/bia-pain-bache/BPB-Worker-Panel, https://github.com/cmliu/edgetunnel
**Trust:** both `community`. **Licence:** BPB GPL-3.0, edgetunnel GPL-2.0.
**Upstream activity:** BPB v5.1.1 (2026-07-19, last push 2026-07-20), edgetunnel push 2026-12-15. zizifn/edgetunnel, the original, has had no push since 2024-11-27: unmaintained. Checked 2026-12-16.
**One line:** a script on Cloudflare's edge that speaks VLESS or Trojan over WebSocket. No server, no server IP to block.

- **Choose it** as a personal or family fallback when every server IP is blocked.
- **Do not sell it.** The free plan is sized for a few people, and Cloudflare's self-serve terms, section 2.2.1(j), forbid using the services for a VPN or similar proxy service. The account, with every domain in it, can be closed.
- Use a separate Cloudflare account that holds nothing else. The operator creates accounts and accepts terms, not the agent.

## 1. Limits

| Limit | Free | Paid |
|---|---|---|
| Requests per day | 100,000 | No daily limit |
| CPU time per request | 10 ms | 30 s default |
| Simultaneous outgoing connections per request | 6 | 6 |
| Subrequests per request | 50 | 10,000 |
| Over the daily limit | Error 1027 until the next day (UTC, verify) | |

- Each proxied connection is at least one request. BPB's README says 100,000 a day suits two or three users.
- No general UDP: voice calls, games and QUIC do not work. DNS goes through DoH.
- A Worker cannot open a TCP connection to Cloudflare's own addresses. Sites behind Cloudflare need a "proxy IP": a third-party server that forwards. That stranger sees which sites are visited. Use your own when you can.
- The exit address changes and is a datacentre address. Banks and some shops reject it.

## 2. BPB panel

| Item | Value |
|---|---|
| Protocols | VLESS and Trojan over WebSocket, plus WARP configs (WireGuard) |
| Deploy | BPB Wizard (web or command line), Workers or Pages |
| Outputs | Subscriptions for Xray, sing-box and Clash/mihomo apps |
| Functions | Fragment, clean IPs, proxy IPs, routing rules, chain proxy, DoH |
| Docs | https://bia-pain-bache.github.io/BPB-Worker-Panel/ |

The wizard is offered as `curl | bash` and as a web page. Both get access to the Cloudflare account. Read before running:

```bash
curl -fsSL -o bpb-install.sh https://raw.githubusercontent.com/bia-pain-bache/BPB-Wizard/main/install.sh
less bpb-install.sh
```

After the deploy:
1. Open the panel, set a long password at once.
2. Put a custom domain on it. The free `workers.dev` and `pages.dev` names are filtered by many carriers.
3. Set clean IPs per carrier, see [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md#8-clean-ip-selection).
4. Turn fragment on only if TLS resets without it.
5. Keep the panel URL private. Anyone with the URL and password has the keys.

Minimum app versions from the BPB README: v2rayNG 2.2.3, v2rayN 7.22.5, Streisand 1.6.71, sing-box 1.12.0.

## 3. edgetunnel

Deploy by hand, so you see what you run:

1. Download `_worker.js` from a fixed commit of the repo and read it. It is large and changes daily.
2. Cloudflare dashboard, Workers, create a Worker, paste the file. Or Pages, upload the archive, then deploy a second time after setting variables.
3. Variable `ADMIN` (as a secret): the panel password. It is required.
4. KV binding with the name `KV`. Without it settings are not saved.
5. Custom domain, for example `edge.example.com`.
6. Open `https://edge.example.com/admin`.

| Variable | Purpose |
|---|---|
| `UUID` | Fixes the user ID (must be UUIDv4) |
| `KEY` | Short path for a quick subscription. A guessable value gives the config to anyone |
| `PROXYIP` | Your own forwarder for sites behind Cloudflare |
| `OFF_LOG` | `1` turns off visit logs in KV |

Defaults that come from third parties (proxy IP, subscription converter) send user traffic or configs to strangers. Replace them.

## 4. Backup, update, rollback

- Export the KV values and the variables to an encrypted file. The code itself comes from the repo.
- Update: deploy the new file to a **second** Worker, test, then move the domain. Workers also keep earlier deployments: dashboard, Deployments, Rollback.
- Impact of an update: open connections drop once.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Error 1027 | Daily request limit | Dashboard, Workers, usage | Wait, fewer users, paid plan |
| Error 1101 | Script crashed: missing variable or KV | Worker logs | Set `ADMIN`, bind `KV`, deploy again |
| Works on fixed line, not on mobile | Domain or edge range blocked | Test with another clean IP | Clean IP, custom domain |
| Google opens, sites behind Cloudflare do not | No working proxy IP | Open two such sites | Change proxy IP |
| Telegram calls, games fail | No UDP | Normal | Use a server method |
| Subscription opens as a web page in the app | Wrong URL or login page | `curl -sI` the link | Copy the subscription link from the panel |
| Dead for everybody at once | Account or Worker suspended | Cloudflare e-mail | New separate account is not a plan. Move to a server |
| Connects, stops after some minutes | WebSocket closed by the edge | Normal on deploys and limits | Client reconnects |

## 6. Use from a filtered country

> Collected in Iran. The relay pattern is the same elsewhere; what gets blocked is not: [Russia](../../references/russia-filtering.md), [China](../../references/china-filtering.md).

- The visible part is your domain in the SNI. When it is blocked, every clean IP fails too.
- Keep one spare domain already attached to the Worker.
- For paying customers put a real server behind the CDN instead: [xhttp-ws-grpc-cdn.md](xhttp-ws-grpc-cdn.md). The terms risk is the same, the limits are not.

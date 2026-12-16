# PPanel, one-key scripts, converters and server probes

What you meet on servers of Chinese-speaking operators besides the two big shop panels: newer panels, root scripts that install a whole server, web services that rewrite subscriptions, and monitoring with a remote shell. Checked 2026-12-16. Scripts were read, not run.

Big panels: [xboard-v2board.md](xboard-v2board.md), [sspanel-uim.md](sspanel-uim.md). Node programs: [node-backends.md](node-backends.md).

| Part | Biggest risk in one line |
|---|---|
| Panels of one person | nobody else read the payment code |
| One-key scripts | root access from a moving URL, no hash, sometimes the firewall is switched off |
| Converters | the owner of the converter sees every subscription link and every node |
| Probes | one web login controls a shell on every server |

## 1. PPanel

| | |
|---|---|
| Source | [backend](https://github.com/perfect-panel/backend) (GPL-3.0, v2.1.0 of 2026-12-01, last push 2026-12-13), [frontend](https://github.com/perfect-panel/frontend) (GPL-3.0, 2026-12-16), [ppanel-node](https://github.com/perfect-panel/ppanel-node) (MPL-2.0, 2026-12-01) |
| Trust | `community`, active |
| What it is | shop and user panel written in Go, with its own node. A newer design than V2Board |
| Choose it | new project, you want signed releases and a clean API, and you can live with fast changes |
| Do not choose it | you need many themes and plugins, or a node program of the V2Board family. Version 2.0.0 is from 2026-11-22, so it is young |

| Item | Value |
|---|---|
| Install dir | `/opt/ppanel-server`, config `etc/ppanel.yaml`, secrets `etc/ppanel.env` |
| Service | systemd unit, own system user `ppanel` |
| Port | 8080. The setup wizard answers on 127.0.0.1 only |
| Database | PostgreSQL 16+, MySQL 8.0+ or MariaDB 11.8+, plus Redis 6+ |
| Node | `/etc/PPanel-node/`, polls `GET /v2/server/{server_id}` and `/v1/server/*` |
| Check | `ppanel healthcheck` in the container |

Install. The release has `SHA256SUMS` and the script checks it, which is better than the rest of this page:

```bash
cd "$(mktemp -d)"
curl -fsSLo install.sh https://raw.githubusercontent.com/perfect-panel/backend/main/script/install.sh
less install.sh
PPANEL_VERSION=v2.1.0 bash install.sh
ssh -L 8080:127.0.0.1:8080 root@203.0.113.10      # from your laptop, then open http://127.0.0.1:8080/init
```

- Without a set password the first admin password is printed **once** in the log. Read it, change it, and clear the log copy.
- `TrustedProxies: []` trusts loopback and private ranges. Set the exact proxy address when the panel shares a private network with others.
- `AllowedOrigins` gets the real frontend address, not `*`.
- Upgrade order: backend first, then node. An older backend lacks the calls for device limits, and the node then refuses new devices of limited plans.
- Rollback: old binary and old database together. Take a dump before each upgrade.
- Migration from V2Board exists as a "legacy" mode that points to the old database (`docs/design/legacy-v2board.md`). Stop writes on the old site first. Test on a copy.
- The node also has a `traffic-outbox/` directory: traffic that was not delivered. Keep it on a persistent disk and do not delete it during a repair.

Security: no advisory on GitHub and no CVE in NVD on 2026-12-16. The project has a `SECURITY.md`.

## 2. Other panels

| Panel | State 2026-12-16 | Licence | Note |
|---|---|---|---|
| [ProxyPanel/ProxyPanel](https://github.com/ProxyPanel/ProxyPanel) | last push 2026-11-23 | GPL-3.0 | Laravel, from the SSRPanel line, own node API. `community` |
| [slinxlink/node](https://github.com/slinxlink/node) | 2026-12-13, first commit June 2026 | MIT | sing-box node manager that can also serve shop panels. Young. `unverified` |
| [huangming774/rust-xboard](https://github.com/huangming774/rust-xboard) | 2026-12-09 | Apache-2.0 | rewrite of Xboard, one person. `unverified` |
| x-ui, 3x-ui, s-ui | | | [x-ui.md](x-ui.md), [3x-ui.md](3x-ui.md), [s-ui.md](s-ui.md). `vaxilu/x-ui` is unmaintained since 2024-08 |

Before you take money with a panel from this list, read three files: payment callback, login, subscription token. Ask in what way the callback signature is checked and what happens with the same callback twice.

## 3. One-key scripts

| Script | State 2026-12-16 | Licence | Installs to | What reading it showed |
|---|---|---|---|---|
| [233boy/sing-box](https://github.com/233boy/sing-box), [233boy/Xray](https://github.com/233boy/Xray) | 2026-11-02 | GPL-3.0 | `/etc/sing-box`, logs `/var/log/sing-box`, menu `sb` | every download uses `wget --no-check-certificate`, no hash. Self-signed links carry `insecure=1` |
| [mack-a/v2ray-agent](https://github.com/mack-a/v2ray-agent) | 2026-12-15 | AGPL-3.0 | `/etc/v2ray-agent`, menu `vasma` | 13,000 lines. Opens ports in ufw or firewalld and leaves the firewall on. Takes the newest core release |
| [fscarmen/sing-box](https://github.com/fscarmen/sing-box), [ArgoX](https://github.com/fscarmen/ArgoX), [sba](https://github.com/fscarmen/sba) | 2026-12-13, 12-10, 11-15 | GPL-3.0 | `/etc/sing-box` | counts runs on a third-party host. **Calls the Cloudflare API with `--no-check-certificate` while it sends your API token.** When you supply your own REALITY private key and a local tool is missing, it sends that **private key** to a third-party host to get the public one (`generate_reality_keypair`) |
| [yonggekkk/x-ui-yg](https://github.com/yonggekkk/x-ui-yg) | 2026-12-16 | none | `/usr/local/x-ui` | downloads with `--insecure`. The install asks about open ports, and the **default answer** stops firewalld and ufw, sets SELinux to permissive and **flushes iptables**. Default user and password: 6 characters each, made from the clock |
| [yonggekkk/argosbx](https://github.com/yonggekkk/argosbx), [sing-box-yg](https://github.com/yonggekkk/sing-box-yg) | 2026-12-16 | GPL-3.0 | `$HOME/agsbx` (argosbx) | `curl -k` to several small third-party hosts for address and region |
| [crazypeace/xray-vless-reality](https://github.com/crazypeace/xray-vless-reality), [naive](https://github.com/crazypeace/naive) | 2026-11-23, 2025-12-31 | AGPL-3.0 | | small, can be read in minutes |
| [teddysun/across](https://github.com/teddysun/across) | 2026-04-04 | Apache-2.0 | | old and known, BBR and system tools |
| [Misaka-blog/hysteria-install](https://github.com/Misaka-blog/hysteria-install) | 2024-04-18 | none | | unmaintained |

A password of 6 hex characters has only about 16 million values. Change user, password, port and path at once, and put the panel behind SSH or HTTPS.

How to use such a script with less risk:

```bash
R=233boy/sing-box; F=install.sh
SHA=$(curl -fsS "https://api.github.com/repos/$R/commits/main" | jq -r .sha); echo "$SHA"
mkdir -p /root/reviewed && cd /root/reviewed
curl -fsSLo "$F" "https://raw.githubusercontent.com/$R/$SHA/$F" && sha256sum "$F" | tee "$F.sha256"
grep -nE 'curl|wget|bash <|eval|base64|iptables|ufw|firewalld|crontab|authorized_keys' "$F"
bash -n "$F" && less "$F"
```

1. Fresh VPS only, never on a server with customers. Snapshot first. Rollback is the snapshot: uninstall options leave cron lines, rules and alias entries behind.
2. Note before and after: `ss -Hltnup`, `nft list ruleset`, `crontab -l`, `systemctl list-unit-files --state=enabled`. Compare.
3. After the install check the firewall again: `ufw status verbose` or `nft list ruleset`.
4. Set `insecure` links aside. Use a real certificate, or a pinned hash.
5. Never give a script a Cloudflare token for the whole account. One zone, DNS edit only, revoked after the install.
6. For a paid service write the config by hand, from the [direct guides](../direct/README.md). A script saves ten minutes once and costs an evening at each change.

When a customer or a new colleague brings such a server: treat panel password, keys and tokens as known to others, and rebuild it instead of repairing it.

## 4. Subscription converters

A converter takes your link and returns a Clash, sing-box or Surge file. The **operator of a public converter receives the whole subscription**: all servers, uuids, passwords. Public instances also log, and some add their own nodes or rules.

| Tool | State 2026-12-16 | Licence | Notes |
|---|---|---|---|
| [tindy2013/subconverter](https://github.com/tindy2013/subconverter) | last release v0.9.0 (2024-04-08), last push 2026-07-09 | GPL-3.0 | old protocol list. CVE-2022-28927: code execution in v0.7.2. CVE-2020-35579: request loop in 0.6.4 |
| [MetaCubeX/subconverter](https://github.com/MetaCubeX/subconverter) | v0.9.2 (2025-12-02), last push 2026-02-09 | GPL-3.0 | fork for mihomo |
| [asdlokj1qpi233/subconverter](https://github.com/asdlokj1qpi233/subconverter) | 2026-10-27 | GPL-3.0 | fork with AnyTLS, Mieru, Hysteria2. One person |
| [sub-store-org/Sub-Store](https://github.com/sub-store-org/Sub-Store) | 2026-12-16 | AGPL-3.0 | runs inside Surge, Loon, Stash and others, or as a server. The most active one |
| [7Sageer/sublink-worker](https://github.com/7Sageer/sublink-worker) | 2026-12-01 | MIT | on Cloudflare Workers |
| [gooaclok819/sublinkX](https://github.com/gooaclok819/sublinkX) | 2025-06-14, **unmaintained** | MIT | CVE-2025-6669 and CVE-2025-6774 up to 1.8. Do not use |
| [cmliu/CF-Workers-SUB](https://github.com/cmliu/CF-Workers-SUB) | **archived** 2026-06-25 | Apache-2.0 | do not start new |

Rules:

- Let the panel produce the formats. Xboard, PasarGuard and others already do. A converter is a repair for a missing format.
- Run your own, on localhost behind the subscription domain, with `api_mode=true` and your own `api_access_token`. The service opens any address that a caller gives it, so block private ranges and the cloud metadata address with the firewall.
- Pin the rule templates. An external rule file is a list that somebody else can change tomorrow. Copy it.
- Send the `Subscription-Userinfo` header through, or the app shows no quota.
- Tell customers in the help page: never paste the link into a converter website. Reply text: [support-playbook-zh.md](../clients/support-playbook-zh.md#12-common-replies).

Rule lists that clients use: [Loyalsoldier/clash-rules](https://github.com/Loyalsoldier/clash-rules) and [v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat) (GPL-3.0, active), [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat) (GPL-3.0, active), [ACL4SSR](https://github.com/ACL4SSR/ACL4SSR) (CC-BY-SA-4.0, 2026-12-11). [blackmatrix7/ios_rule_script](https://github.com/blackmatrix7/ios_rule_script) is **archived** since 2026-10-27: many old templates still load it, so plan the move.

## 5. Server probes

### Nezha

| | |
|---|---|
| Source | [nezhahq/nezha](https://github.com/nezhahq/nezha), agent [nezhahq/agent](https://github.com/nezhahq/agent), docs https://nezha.wiki |
| State | v2.12.1 (2026-12-13), active. `community` |
| Ports | dashboard and agents on 8008 |
| First login | `admin` / `admin`. Change it before the port is open to the internet |
| Agent | `/opt/nezha/agent/config.yml`, runs as root |
| Power | web terminal, cron commands, file access, tunnel into the network of the agent |

### Komari

| | |
|---|---|
| Source | [komari-monitor/komari](https://github.com/komari-monitor/komari), agent [komari-agent](https://github.com/komari-monitor/komari-agent), docs https://www.komari.wiki |
| State | 1.6.2 (2026-11-20), active, MIT. `community` |
| Port | 25774. The first visitor creates the admin: open it through SSH first |
| Power | remote terminal and commands, unless the agent forbids them |

### Security history

| Product | Advisory | What | Fixed in |
|---|---|---|---|
| Nezha | CVE-2026-46716, 9.9 | an ordinary member runs commands on **all** servers through cron | 2.0.8 |
| Nezha | CVE-2026-62283, 9.9 | terminal or file session of another user taken over with its id | after 2.0.9 |
| Nezha | CVE-2026-53519, 9.1 | path handling under `/dashboard` | 2.0.13 |
| Nezha | CVE-2026-101090, 9.3 | login by OAuth trusts the Host header, 2.2.3 | later 2.x |
| Nezha | CVE-2026-150669, 150670, 150671 | several | 2.6.0 |
| Nezha | GHSA-53gj-x4j5-53vc (2026-12-06), GHSA-r2m8-cp2w-jgp2 (2026-12-09, the first fix was incomplete) | | **2.11.2** |
| Komari | CVE-2025-55300 (2025-08-09) | another website opens a terminal through the browser of the admin | 1.0.4-fix1 |
| Komari | GHSA-jhmr-57cj-q6g9 (2025-08-09) | second factor skipped | 1.0.4-fix1 |
| Komari | GHSA-hxjg-93wc-h8p8 (2026-06-20) | cross-site request | 1.2.2 |
| Komari | GHSA-j2jg, GHSA-h8jh (2026-10-30) | server-side request, script in the frontend | 1.5.0 and 1.6.0 |

Run Nezha 2.11.2 or later and Komari 1.6.0 or later. Anything older with a public dashboard should be treated as a possible break-in of **every** server it watches.

### Safe setup

A probe needs numbers, not a shell. Turn the control functions off **on the agent**, so that a stolen dashboard cannot turn them on.

Nezha agent, `/opt/nezha/agent/config.yml`. Change these keys and leave the rest. Impact: terminal, cron and tunnel stop, the numbers stay. Rollback: the old file and a restart.

```yaml
disable_command_execute: true
disable_nat: true
disable_auto_update: true
disable_force_update: true
tls: true
insecure_tls: false
```

Komari agent, `config.json`:

```json
{
  "endpoint": "https://probe.example.com",
  "token": "REPLACE",
  "interval": 5,
  "disable_web_ssh": true,
  "disable_auto_update": true,
  "ignore_unsafe_cert": false
}
```

1. Dashboard on localhost behind HTTPS and a second login (address list, VPN or an access proxy). The agents need only the agent path.
2. Own host for the dashboard, not the panel server.
3. No public status page with host names and addresses of relays. It is a ready list for whoever wants to block you.
4. Without automatic updates **you** must follow the releases: subscribe to them on GitHub.
5. An agent as its own user works when the shell is not needed.
6. Alternative without any remote shell: [guides/server/monitoring.md](../server/monitoring.md).

[cppla/ServerStatus](https://github.com/cppla/ServerStatus) (MIT, 2026-12-02) and [ServerStatus-Hotaru](https://github.com/cokemine/ServerStatus-Hotaru) (MIT, 2025-12-09) show numbers only, with no command channel. For a wall display that is enough.

## 6. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Firewall empty after a "simple" install | the script flushed it | `nft list ruleset`, `ufw status` | restore your rules, [firewall.md](../security/firewall.md) |
| Server scans others or uses CPU at night | open panel with a weak password, or a probe with shell | `ss -tnp`, `crontab -l`, `/etc/systemd/system`, `authorized_keys` | [incident-response.md](../security/incident-response.md). Rebuild |
| Converter gives an empty or old file | protocol unknown, User-Agent, cached answer | open the panel link with the same User-Agent | native format of the panel |
| Agents offline after a dashboard update | secret or TLS setting changed, gRPC not passed by the proxy or CDN | agent log | second host name without CDN for agents |
| PPanel node refuses new devices | backend older than the node | node log | update the backend |
| Clash rules stop loading | archived or moved rule repository, GitHub raw blocked in the mainland | client log | host the copy on your own domain |

## 7. Use from China

- `raw.githubusercontent.com` and GitHub releases are slow or blocked from the mainland. Scripts solve it with public "GitHub proxy" sites. Such a site can change the file that root executes. Download abroad, check the hash, copy by `scp`.
- Do not publish a shop, a probe and nodes on one domain. Section 2.3 of [china-filtering.md](../../references/china-filtering.md#23-tls-sni-and-http-host-m) explains why.
- Groups and channels that offer "cracked" versions of paid panels and node programs are a known way to lose a database. A free build of a licensed binary has no author you can ask.

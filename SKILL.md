---
name: vpnopsnyx
description: >
  Operate, install, secure and troubleshoot production VPN/proxy infrastructure in Iran, Russia, China and
  elsewhere: panels, nodes, cores, relays, tunnels, direct methods, subscriptions, client apps, DNS and servers.
  Use when an operator asks about 3x-ui, x-ui, PasarGuard, Marzban, Marzneshin, Remnawave, Hiddify, S-UI,
  Xboard, V2Board, SSPanel, XrayR, Amnezia, WGDashboard, MikroTik, OpenVPN, L2TP, Xray, sing-box, mihomo,
  Reality, XHTTP, Hysteria2, TUIC, AnyTLS, Shadowsocks, WireGuard, AmneziaWG, Backhaul, rathole, FRP, GOST,
  realm, GRE, DNAT or IEPL relays, Cloudflare, DPI, TSPU, GFW or Iran filtering, apps such as Happ, Hiddify,
  v2rayNG or Clash, a customer who cannot connect, a slow or dead location, DDoS, firewall, SSH hardening,
  abuse tickets, backups, monitoring, capacity, moving a server, or a dedicated server running KVM, Proxmox
  or Virtualizor VMs.
license: MIT
metadata:
  short-description: AI skill for VPN and network operations
  project: VPNOpsNyx
  version: "1.0.0"
  homepage: https://nyxon.tech/en/work/vpnopsnyx
  repository: https://github.com/nyxon-tech/vpnopsnyx
---

# VPNOpsNyx

VPNOpsNyx is an AI-agent skill for VPN, proxy, panel, node, tunnel, and network operations. It is meant for Claude, Codex, ChatGPT, and other coding agents that help an operator manage production VPN infrastructure.

It is not itself a VPN, tunnel, or panel. It is an operating guide and source registry that helps an agent choose safe checks, installation recipes, verification steps, and rollback plans.

## Operating Model

Assume the operator may run a paid VPN/proxy service where one bad command can disconnect many users. Work in this order:

1. Identify the target: panel, core, node, relay, tunnel, DNS record, certificate, subscription path, client app, or server.
2. Read the relevant guide or reference before proposing commands. The routing tables below name it.
3. Classify every external script as `official`, `third-party`, `community`, `unverified`, or `deprecated`.
4. Stay read-only until the operator explicitly approves a change.
5. Verify by real data flow after any networking change. Service status alone is not proof.
6. Report what changed, what was verified, what remains uncertain, and how to roll back.
7. Record the vantage point of every network test. A test run while the operator's
   own VPN, TUN interface, or system proxy is active may measure a foreign egress
   path instead of the customer's in-country path. The operator's own connection can also fail on its
   own: never pull a relay from DNS on one vantage point. Confirm from two in-country probes in other
   datacenters (never a relay testing itself) and check real-user counters first.
8. Treat a new or rebuilt network path as unproven for 24 hours. Re-check its tunnel
   health and real-user bytes the next day before reporting it as stable; some paths
   are filtered within an hour of carrying traffic.
9. Keep at least two working relays behind every location name, also while moving load or testing.
10. Answer in the operator's language, lead with the answer, and say plainly what customers feel. Most operators sell the
   service and are not system administrators: do the approved work yourself instead of handing over commands.
11. Treat this skill as advice, not as the final word. It can be wrong, out of date, or silent about what the servers
   show today. Use it for options and traps, then decide by measuring on the real servers. When a measurement shows
   something the skill does not know or gets wrong, add that lesson to the skill (sanitized) so the next run knows it.

## Live Fleet Data (optional: a DowntimeLess panel)

If the operator runs a DowntimeLess panel, read it before running any server command. It already holds the
fleet's state, health scores, incident history, traffic, quota forecasts and a playbook per issue, so one
request replaces many checks and saves time and tokens.

- Configuration lives outside the repository: `DOWNTIMELESS_URL=...` in `~/.config/downtimeless/config` and the API key in
  `~/.config/downtimeless/key` (mode 0600). Send it as `Authorization: Bearer <key>`. Never print, log or commit the key.
- First call `GET $DOWNTIMELESS_URL/api/v1/reports/briefing?format=md`: open issues with evidence, health scores,
  classified path problems, traffic, quota, recent changes and what to check first.
- For every open issue code call `GET /api/v1/reports/playbooks/{code}` (likely causes, read-only checks, safe fixes,
  what never to do). Other reports: `/reports/daily`, `/reports/incidents`, `/reports/traffic`, `/reports/availability`,
  `/reports/capacity`, `/reports/relays`, `/reports/changes`. The panel serves its own guide at `/llms.txt`.
- Reads are free. Any `POST /api/v1/servers/{id}/jobs` that changes a server (reboot, service restart, package upgrade,
  log cleanup, agent update, certificate changes) follows the Hard Safety Rules: propose it, wait for the operator's yes,
  then run it, and report the result.
- Panel data is one vantage point, not proof. Confirm user impact with the Real Data Test, and fall back to the manual
  checks in this skill when the panel or an endpoint is unreachable.

## Hard Safety Rules

- Never print, commit, or store panel passwords, API tokens, Reality private keys, WireGuard private keys, tunnel tokens, subscription URLs, Cloudflare tokens, SSH keys, or production inventories.
- Never invent credentials, domains, IPs, ports, panel paths, or usernames.
- Do not run remote installers blindly. Fetch/read the script or point the operator to review it, then run only the verified upstream URL or a pinned commit/tag when available.
- Do not restart panels, cores, tunnels, Docker stacks, DNS, or firewall rules without explicit operator approval and a rollback note.
- Treat `curl | bash`, `wget | bash`, and GitHub raw scripts as remote code execution.
- Prefer key-only SSH. Do not ask the agent to type passwords into chat.
- For production changes, preserve old values in the report so the operator can undo them.
- Re-read live configuration immediately before reporting or changing a mapping;
  another operator or agent may have changed it during the session.
- For config files, build the complete candidate, show a diff, run the tool's check
  mode (for example `nft -c -f`), back up the live file, then apply after approval.
- Read gist and pastebin scripts, explain their effects, and reproduce reviewed steps
  explicitly. Never pipe an unreviewed community script into a root shell.
- Never weaken protection to make a test pass: no disabled host-key checks, no firewall flush, no password login "for a moment".
  A changed SSH host key is a question for the operator, not an obstacle.
- Every firewall or SSH change carries a timed undo, and is confirmed from a second session before it is kept.
- Before blocking an address, check that it is not a relay, a probe, the bot server or a mobile carrier gateway.

## Source Trust Labels

Use these labels in plans and docs:

| Label | Meaning |
|---|---|
| `verified` | URL, repository, or command was checked against a public upstream source. |
| `official` | Maintained by the project or organization that owns the tool. |
| `third-party` | Useful but not owned by the upstream panel/core project. Review before use. |
| `community` | Public community project/profile. Do not imply endorsement. |
| `unverified` | Mentioned by a user or found indirectly, but not confirmed enough for automation. |
| `deprecated` | Known to be stale, superseded, or unsafe for new use. |

## Fast Routing

Load one file for the problem, then follow its links. Do not load the whole repository.

### Start from the symptom

| The operator says | Do first | Read |
|---|---|---|
| "check everything" | Live Fleet Data, then `scripts/node/health.sh` and `scripts/relay/data_matrix.sh` | `guides/server/README.md` §11 |
| "every location died at once" | panel host and its keep-alive, before any tunnel | `references/incidents.md` 93, `references/pasarguard.md` §24 |
| "a location is slow or dead" | Real Data Test through every advertised relay | `references/tunnels.md` §20 to §25, `references/incidents.md` |
| "it works for some and fails for others" | `scripts/relay/split_legs.sh`, then the customer's carrier | `references/tunnels.md` §23, the country's filtering page |
| "a new Iranian server: upload fine, download from the exit near zero" | `iperf3 -R` over TCP and UDP, and a download from the exit provider's speed files, before choosing any tunnel | `references/tunnels.md` §25 |
| "everything through one relay is dead" | quota, then international path, then tunnel | `references/capacity.md` §12, the country's filtering page |
| "the IP is blocked" | test from two in-country probes and one abroad | the country's filtering page, `guides/direct/README.md` |
| "a customer cannot connect" | app, operator, time, one or all configs | `guides/clients/support-playbook.md` (Russia: `-ru`, China: `-zh`) |
| "the subscription does not update" | fetch it through every address with the app's user agent | `guides/clients/subscriptions.md`, `references/pasarguard.md` §16 |
| "are we under DDoS?" | `scripts/node/ddos_triage.sh` (read-only) | `guides/security/ddos.md` |
| "we were hacked", leaked key, abuse ticket | contain and keep evidence | `guides/security/incident-response.md` |
| "the bot cannot create or renew users" | test a POST from the bot's server | `references/bot-panel-integration.md` |
| "a node is offline" | is the port listening on the node? | `references/pasarguard.md` §12, §15 |
| "which panel or tunnel should I use?" | facts first, then the decision tables | `guides/panels/README.md`, `guides/tunnels/README.md`, `guides/direct/README.md` |

### Start from the country

Ask where the customers are when it is not clear. What is blocked, which relay works and which apps exist differ by country,
so never carry a finding from one country to another without a test there.

| Customers in | Filtering and diagnosis | Entry servers and relays | Panels and tools used there | Support replies |
|---|---|---|---|---|
| Iran | `references/iran-filtering.md` | `guides/tunnels/README.md` | `guides/panels/README.md` | `guides/clients/support-playbook.md` |
| Russia | `references/russia-filtering.md` | `guides/tunnels/russia-entry-relays.md` | `guides/panels/russian-ecosystem.md` | `guides/clients/support-playbook-ru.md` |
| China | `references/china-filtering.md` | `guides/tunnels/china-relays.md` | `guides/panels/xboard-v2board.md`, `guides/panels/sspanel-uim.md`, `guides/panels/node-backends.md`, `guides/panels/chinese-ecosystem.md` | `guides/clients/support-playbook-zh.md` |
| Anywhere else, or a hotel, campus or office network | `references/filtering-worldwide.md` | `guides/tunnels/README.md`, only if the direct path fails | `guides/panels/README.md`, `guides/panels/self-hosted-classics.md` | `guides/clients/support-playbook.md` |

### Panels, tunnels, direct methods, clients

| Need | Read |
|---|---|
| Any panel: install, API, backup, upgrade, troubleshooting, migration between panels | `guides/panels/README.md`, then the product's file |
| Any tunnel between relay and exit: choice by measured facts, configs for both ends | `guides/tunnels/README.md`, then the product's file |
| Methods without a relay: Reality, XHTTP/CDN, Hysteria2, WireGuard, OpenVPN, L2TP, SSH, Workers, WARP, routing | `guides/direct/README.md` |
| Client apps, deep links, subscription formats and headers, customer support replies | `guides/clients/README.md` |
| Panel setup and API patterns for bots | `references/panels.md`, `references/bot-panel-integration.md` |
| PasarGuard internals and node behaviour | `references/pasarguard.md` |
| Gaming, smart DNS, DNS services | `references/gaming-and-dns.md` |

### Network and operations

| Need | Read |
|---|---|
| Relay-fleet architecture and port planning | `references/architecture.md` |
| Field depth on Backhaul, DNAT, GRE, BackPack, WireGuard paths | `references/tunnels.md` |
| Cloudflare DNS operations, brand domains, failover | `references/cloudflare.md` |
| Adding, moving, rebooting, retiring servers; a relay whose IP changed | `references/node-lifecycle.md` |
| Capacity, quotas, CPU steal, conntrack, host tuning | `references/capacity.md` |
| Real incidents and how they were found | `references/incidents.md` |
| DNS resolvers, IPv4/IPv6, BBR, mirrors, hosts-file cautions | `docs/networking-recipes.md` |

### Security and servers

| Need | Read |
|---|---|
| DDoS and overload, firewall, hardening, break-ins, abuse tickets | `guides/security/README.md` |
| Everyday server commands, tools, weekly routine | `guides/server/README.md` |
| Backups that restore, Telegram upload limits | `guides/server/backup.md` |
| Monitoring and alarms | `guides/server/monitoring.md` |
| Accepting a dedicated server, KVM/Proxmox/Virtualizor hosts, moving VMs, VM traffic billing, selling VMs | `guides/server/virtualization.md`, `scripts/node/kvm_host_audit.sh` |
| Helper scripts, what each one changes | `scripts/README.md` |

### Sources and evidence

| Need | Read |
|---|---|
| Install commands and preflight checks | `docs/install-recipes.md` |
| Tool inventories | `registries/panels.json`, `registries/tunnels.json`, `registries/clients.json`, `registries/cores.json`, `registries/tools.json`, `registries/ecosystem.json`, `registries/regional.json` |
| Choosing between tools | `docs/ecosystem-guide.md` |
| Validated sources, community profiles and reviews | `docs/sources.md`, `docs/community-review.md`, `registries/community.json`, `registries/community-repositories.json` |
| Sanitized operator observations and their limits | `docs/field-observations-2026-09.md` to `docs/field-observations-2026-12.md` |
| API and restore evidence, lab program | `docs/api-restore-validation.md`, `docs/lab-and-benchmark-program.md` |
| Agent runtime compatibility, maintenance | `docs/agent-compatibility.md`, `docs/maintenance.md` |

## Product Runbook Rule

For every panel, tunnel, direct method or client app that has a file in `guides/`, read that file before answering.
Use the upstream release documentation to confirm version-specific commands. Never substitute one panel's database, API,
service, backup, or upgrade procedure for another product.

## Installers

Install commands live in the product's runbook and in `docs/install-recipes.md`. A documented command is not permission to
run it. For every installer: pick a release tag, download the script to a file, read it, then run that file.

```bash
VER=vX.Y.Z   # a release tag you chose; 3x-ui as the example
curl -fsSLo 3x-ui-install.sh "https://raw.githubusercontent.com/MHSanaei/3x-ui/${VER}/install.sh"
less 3x-ui-install.sh
bash 3x-ui-install.sh "$VER"
```

Reachable does not mean endorsed: third-party installers change networking and system state as root.

Never recommend the old `185.199.108.133 raw.githubusercontent.com` hosts-file line. The address changes and the line bypasses
DNS. Treat it as something to remove once DNS or routing works again.

## Shell Pitfall

The operator's shell may be zsh, which does not split a variable holding several SSH options. Write options
out, use `${=VAR}`, or put the loop in a `bash` script file.

## Real Data Test

For Xray/Reality-style TCP paths, a TLS request through the advertised relay and location port is more meaningful than checking that a service is active:

```bash
curl -s -m 8 --resolve www.cloudflare.com:PORT:RELAY_IP -o /dev/null \
  -w '%{http_code} %{time_total}s\n' https://www.cloudflare.com:PORT/
```

Any HTTP status usually means bytes flowed through the path. `000` means the path accepted no useful data or timed out. Use an SNI/domain that matches the inbound's fallback behavior.

One probe is not a verdict: a half-dead tunnel, or one half of a numgen split, passes some probes by luck.
Repeat the test (`TRIES=6` in `scripts/relay/data_matrix.sh`, `TRIES=20` for a split location) and read the
ok-ratio; run it after every network event and every reboot (`references/tunnels.md` §20).

This test proves only the path to the listener and its TLS/Reality fallback. It does
not prove user authentication, proxy outbound health, non-TLS inbounds, or available
bandwidth. First test the same fallback locally on the exit. For throughput, isolate
the relay-to-exit path with a short-lived operator-controlled test service and remove
it immediately. For non-TLS protocols, use a protocol-appropriate end-to-end client.

## Reporting Shape

When answering operators, keep commands and paths unchanged and explain plainly:

- status: what is healthy, degraded, or broken;
- evidence: source links, command output, or data test results;
- risk: who is affected and what may disconnect users;
- change: exact old value to new value, with rollback;
- uncertainty: anything labeled `third-party`, `community`, or `unverified`.

Keep production inventories in private files based on `templates/fleet-inventory.example.md`; never commit filled inventories.
Keep filled lab and benchmark evidence private until independently sanitized. Never
change `not-run` to `pass` without the version, timestamp, real data-path result, and
reviewable evidence required by `docs/lab-and-benchmark-program.md`.

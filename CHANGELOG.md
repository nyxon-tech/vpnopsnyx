# Changelog

All notable changes to VPNOpsNyx are documented here.

## Unreleased

### Added

- `guides/server/virtualization.md`: checking a new dedicated server, base preparation of a KVM host, network changes with an automatic rollback, what a Virtualizor install changes (bridge, DNS, VM network, storage), moving VMs with plain libvirt and a new address, bringing running VMs into the panel, traffic accounting and billing, reseller licences and time-limited vendor keys, tunnels and conntrack after a move; choosing a platform (libvirt, Proxmox VE, Virtualizor, VirtFusion, SolusVM, Incus), burn-in tests, VM sizing and virtio multi-queue, abuse protection and provider address rules for selling VMs, VM and panel backups.
- `scripts/node/kvm_host_audit.sh`: read-only audit of a KVM host and its VMs.
- `registries/tools.json`: virtualization platforms and helper scripts.
- `references/iran-filtering.md`: a relay provider that drops all inbound UDP from abroad, and the two-way echo test that tells it apart from WireGuard fingerprinting.

## [1.0.0] - 2026-12-16

### Added

- Runbooks for every panel, tunnel and direct method the project knows, each with install, configuration for both ends where it applies, checks, backup, upgrade, troubleshooting and rollback: `guides/panels/`, `guides/tunnels/`, `guides/direct/`.
- Client apps: `guides/clients/` with app choice per platform, deep links, subscription formats and headers, and a support playbook with ready replies.
- Security: `guides/security/` for DDoS and overload, firewall, hardening, break-ins, leaked secrets and abuse tickets.
- Servers: `guides/server/` with a command cookbook, tools, backups that are restore-tested, and monitoring.
- `references/bot-panel-integration.md` and `references/gaming-and-dns.md`.
- Field lessons of December 2026: incidents 93-113 and `docs/field-observations-2026-12.md`, with new sections in the PasarGuard, tunnel, capacity, node lifecycle, Cloudflare, filtering and architecture references.
- Scripts: `node/ddos_triage.sh`, `node/edge_guard.sh`, `node/egress_guard.sh`, `node/security_audit.sh`, `node/ssh_harden.sh`, `node/steal.sh`, `relay/split_legs.sh`, `relay/relay_conns.sh`.
- CI: shellcheck, Python compile, behaviour tests of the firewall guards in network namespaces (`tests/guards.sh`), a scan for public server addresses, and a check of every relative link and script path.

- Country by country: dated filtering pages for Russia, China and the rest of the world next to Iran, entry-server runbooks for Russia and China, the panels and tools used in each community, and support playbooks with ready replies in Russian and Chinese.
- Community registry extended to worldwide, Russian-speaking and Chinese-speaking projects.

### Changed

- `SKILL.md` routes from the symptom first, then by country, then by topic.
- The README in four languages has a new banner in each language, a country table and a link to the project page on nyxon.tech.
- 3x-ui API paths updated: the client endpoints moved to `/panel/api/clients/` in v3.1.0.

### Fixed

- A negative 3x-ui `expiryTime` is a duration in milliseconds, not days.
- SOCKS5 is no longer suggested as a cure for stalled plain-HTTP panels, because it does not encrypt.
- Refund advice after a timeout: only after the panel answered and nothing had changed.
- "A new node needs a panel restart" and "GRE works or fails per datacenter" were too strong and are corrected.
- References to helper scripts that were never published.

### Added since 0.6.0, September to early December

- Added field lessons from late November to 1 December 2026: incidents 84-92 (brand domains left on dead relays, subscription names keeping a dead address, a relay losing only its international path, a reinstalled relay, resets on a saturated relay, repeated reverse-tunnel degradation, a shared-host node overwrite, an exit unreachable from the whole country, logins arriving through the VPN), `tunnels.md` §21, `cloudflare.md` §6, `node-lifecycle.md` §17, `capacity.md` §14, `pasarguard.md` §23, and a zsh note in `SKILL.md`. All `operator-observed`.
- Added late November 2026 field observations (`docs/field-observations-2026-11.md`): transport comparison and data-test limits, tunnel monitor and buffer pitfalls, balancing two sibling exits with a timed relay block, RPS result on a busy relay, snapshot clones and database moves, operator mistakes.
- Added: field lessons from a fleet reboot and a cross-border blip: incidents 79-83 (relay-side tunnel server wedged while every status said healthy, reboot-time port self-connect on a shared exit, random-port alert noise, admin-id HTTP 400 notification failures, rebooting a split location and swap on exits), `tunnels.md` §20 (diagnosing and restarting a wedged tunnel server), `node-lifecycle.md` §16 (rebooting hosts one by one with drain and snapshot diff), `pasarguard.md` §22 (notification 400s); `relay/data_matrix.sh` gains `TRIES` sampling, and `SKILL.md` says one probe is not a verdict.

- Added: optional live fleet data from a DowntimeLess panel (`SKILL.md` "Live Fleet Data"): read the panel briefing and per-issue playbooks first, keep the key outside the repository, and still ask before any job that changes a server.
- Added more November 2026 field lessons: incidents 74-78 (conntrack file vs live value on exits, one dead round-robin DNS member failing half the tests, mobile-carrier-only reachability of a relay, a relay IP change and everything that referenced it, secrets reaching the session log), `capacity.md` §13 (BBR, conntrack on every exit, RPS, reading a host survey, upgrade order), `node-lifecycle.md` §15 (relay IP change checklist), a carrier-specific row in `iran-filtering.md`. New `node/host_tune.sh` (audit by default, `APPLY=1` to apply BBR, conntrack and RPS without restarts); fixed a broken row in `scripts/README.md`.
- Added November 2026 field lessons: incidents 67-73 (relay allowlist dropping an ICMP-carried tunnel after a reboot, a host dark on every port from a quota stop, a panel left stopped that a reboot would revive, half-configured bootloader on cloned images, SSH listener lost after an OpenSSH upgrade, unattended panel upgrade with rollback, operator-toolbox traps), `node-lifecycle.md` §14 (removing a whole location) and the scheduling/upgrade checks in §7 and §9, `pasarguard.md` §21 and the restart-policy note in §2, the allowlist trap in `tunnels.md` §15. New `panel/scheduled_panel_update.sh`; `node/apt_upgrade_safe.sh` prints SSH listener, `dpkg --audit` and bootloader-device checks.
- Added: panel-domain rule is about the relay, not the tunnel type (a relay broke POST bodies over GRE too) and must be re-checked after others edit DNS (`pasarguard.md` §16); splitting a location by re-pointing one relay to an idle sibling exit and two-brand shared-exit load (`capacity.md` §10); incidents 47–50; READMEs list lessons 17–19.
- Added `relay/bot_panel_proxy.sh`: password-protected proxy, open only to the bot's IP, so a sales bot abroad can reach panels hosted in the country (`pasarguard.md` §16).
- Redesigned the README in every language (hero, how-it-works diagram, social preview under `assets/readme/`). Added: PasarGuard database pool exhaustion and the panel behind Cloudflare's proxy with the certificate and renewal steps (`pasarguard.md` §19–20), moving one location to another exit on a spare port and servers rebuilt or resized by the provider (`node-lifecycle.md` §12–13), in-country resolution of proxied names and two-probe confirmation before pulling a relay (`cloudflare.md`, `SKILL.md`), provider ticket guidance, incidents 40–46. README lists lessons 13–16.
- Added: subscription-domain path check with a real download (`relay/panel_path_check.sh`, `pasarguard.md` §16), inbound-to-group audit and adding a tunnel inbound/host/groups through the API (`panel/inbound_groups.py`, `pasarguard.md` §18), SNI router for two services on port 443 (`tunnels.md` §18), IP-range and IP-change checklist (§17), backhaul RSS vs bloat, empty DNS names and NXDOMAIN caching, SSH key login disabled on provider images, test-file expiry and relay quota signatures, incidents 34–39. READMEs list lessons 8–12.
- Added persistent GRE relay links (`relay/greunit.sh`, `tunnels.md` §16), relay IP rotation behaviour (§17), panel/subscription domain behind relays and failed-login blocking (`pasarguard.md` §16–17), new filtering signatures, incidents 28–33, and October field notes. One dialed xDi link per exit re-confirmed, including exits shared by two brands; dead links burn CPU.
- Added scripts: `relay/greunit.sh`, `relay/forward_audit.sh`, `panel/auth_failures.sh`, `panel/blocklist.sh`. `relay/gretest.sh` rejects link indexes above 63. READMEs (all languages) list the October field lessons.
- Added October 2026 field lessons: reverse xDi links (exit dials relay) and their survival, one dialed xDi link per exit, next-day re-verification, moving PasarGuard nodes to a new IP (strict TLS, new certificates), slow panel-to-node links, relay quota outages, panel and bot paths through relays, new filtering signatures, server-migration checklist, incidents 17-26.
- Added scripts: `node/bpstatus.sh`, `local/bp_matrix.sh`, `panel/node_edit.sh`, `panel/node_status.py`, `node/node_cert.sh`, `local/dns_brand_audit.sh`. `bptest.sh`/`bplink.sh` accept `BIN` for a second BackPack version; fixed `nettest.sh` deleting its own test file when restarted.
- `relay/dnat.sh` loads `nf_conntrack` at boot, re-applies conntrack limits from the DNAT unit (they were silently lost after reboots) and sizes `nf_conntrack_max` to RAM. READMEs list `scripts/` and the October field notes.
- Added sanitized operator helper scripts under `scripts/` (real-user traffic per relay, health snapshot, per-node usage, relay data matrix, UDP survival, token-safe Cloudflare DNS, reviewed DNAT with dry-run, BackPack test/persistent links, GRE/SIT tests, domestic mirror selection, safe upgrade, reboot verification, provider test file).
- Added weekly read-only Issue and Pull Request reporting.
- Added safe fast-forward synchronization for the personal fork.
- Documented supported GitHub distribution, registry status, and release gates.
- Recorded the latest maintenance review without claiming unperformed infrastructure tests.

## [0.6.0] - 2026-09-28

### Added

- Evidence-gated lab matrix for API, restore, and data-path tests across six panels.
- Anonymized datacenter benchmark schema and operating procedure.
- CI validation that prevents unsupported `pass` states without versioned evidence.
- Community submission form for sanitized lab and benchmark findings.
- Updated source-review and agent routing for the evidence program.

### Changed

- Bumped package metadata to `0.6.0`.

## [0.5.0] - 2026-09-27

### Added

- Dedicated runbooks for 3x-ui, Marzban, PasarGuard, Remnawave, Hiddify, and S-UI.
- Dedicated runbooks for Backhaul, rathole, Paqet, GRE-family tunnels, WireGuard, FRP, and DaggerConnect.
- GitHub Actions for structural validation, JSON validation, link checking, and secret-pattern checks.
- Monthly source-review workflow and maintainer checklist.
- Cross-agent compatibility guidance for Codex, Claude, ChatGPT-compatible, and generic coding agents.
- Initial release documentation and a portable dependency-free validation script.
- Security policy, structured issue form, pull request checklist, and CODEOWNERS.
- Version-specific API probing and restore-drill evidence matrix for major panels.
- Verified BackPack source entry, dedicated operational runbook, registry metadata, and multilingual README links.
- Sanitized field observations covering test vantage points, Reality test limits, tunnel/provider behavior, PasarGuard reboot and port-collision incidents, capacity, safe upgrades, certificates, and Cloudflare token handling.

### Changed

- Expanded `SKILL.md` routing so agents load product-specific operational guidance.
- Bumped package metadata to `0.5.0`.

## [0.4.0] - 2026-09-27

- Added English, Persian, Russian, and Simplified Chinese documentation.
- Added OpenAI/Codex interface metadata, ecosystem registries, community attribution,
  visual assets, verified recipes, and safety guidance.

[0.5.0]: https://github.com/nyxon-tech/vpnopsnyx/releases
[0.6.0]: https://github.com/nyxon-tech/vpnopsnyx/releases
[0.4.0]: https://github.com/nyxon-tech/vpnopsnyx/commits/main

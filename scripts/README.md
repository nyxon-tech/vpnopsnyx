# Operator Scripts

Small, dependency-light helpers extracted from real fleet operations. They contain no
addresses, names, or secrets; every target comes from arguments or environment
variables. Read each script before running it. The header of every file documents its
inputs, where it runs, and how to undo it.

`validate.py` and `validate_evidence.py` in this directory are repository CI checks, not
operator tools.

## Read-only checks

| Script | Runs on | Purpose |
|---|---|---|
| `node/realuse.sh` | exit | Real-user bytes and RTT per relay on one inbound port, from `ss -ti`. Separates "users connect but get no data" from a healthy path. |
| `node/ddos_triage.sh` | any host | One snapshot for "are we under attack?": packet rates, half-open connections, top sources, conntrack, drops, with hints. Run it on a quiet day too, for a baseline. |
| `node/security_audit.sh` | any host | PASS/WARN/INFO list: SSH logins, public ports, firewall, updates, file permissions, keys, failed logins. Changes nothing. |
| `node/steal.sh` | any host | CPU steal live, since boot, and per day from sysstat, ready for a provider ticket. |
| `relay/split_legs.sh` | relay | Every exit behind every DNAT port with its weight and ok-ratio. Finds the dead leg of a split location that a single test passes. |
| `relay/relay_conns.sh` | relay | Users per port, and memory and sockets of each tunnel process. |
| `node/kvm_host_audit.sh` | KVM host | Read-only: host DNS, bridges and ports, storage, Virtualizor licence, and per VM state, autostart, NIC type, tap name, virtio, queues, CPU pinning, RAM; marks VMs on macvtap behind a bridge and taps the panel cannot count. |
| `node/health.sh` | any host | One-line snapshot: CPU busy/steal, NIC rx/tx, TCP retransmits, free download headroom, RAM, disk, failed units, inactive tunnel/DNAT units, stopped containers. |
| `panel/node_usage.py` | PasarGuard panel container | Users and GB per node per hour (MySQL/MariaDB or PostgreSQL), in a read-only transaction. |
| `relay/data_matrix.sh` | an in-country probe that is not one of the relays | TLS/Reality fallback test of every relay × location port. `TRIES=N` repeats each cell and prints the ok-ratio (use 6, or 20 for a location split over two exits, to catch a half-dead tunnel). Proves the listener path only (see `SKILL.md`, Real Data Test). |
| `relay/udp_survival.py` | probe and target | Whether a single UDP flow survives past its first packets, before offering WireGuard, KCP, or QUIC on a path. |
| `local/cf.sh` | operator workstation | Cloudflare DNS listing and A-record add/delete. The token is read from a mode-600 file and never appears in argv or history. |
| `node/bpstatus.sh` | relay or exit | Every active BackPack link with its role, carrier, peer and packet loss to the peer. A unit can be `active` while the path is dead. |
| `panel/node_status.py` | PasarGuard panel container | Every node with address, port, status and the panel's last error message (certificate, port-bind, timeout errors). |
| `local/dns_brand_audit.sh` | operator workstation | Lists A records in one Cloudflare account that point at another brand's relays. |
| `relay/forward_audit.sh` | relay | Every port the relay forwards (nftables DNAT, Backhaul and BackPack maps) and its target; flags ports of another brand (`FORBID`). |
| `panel/auth_failures.sh` | panel host | Failed and successful admin logins per source address from the panel access log. |
| `panel/inbound_groups.py` | PasarGuard panel container | Every inbound with its groups, user counts and hosts; flags inbounds no user can receive (no group) or without an enabled host. |
| `relay/panel_path_check.sh` | in-country probe | GET (~200 KB page) and POST login through every IP of the panel/subscription domain, to catch addresses that pass small requests but stall downloads. |

## Changes (operator approval required)

| Script | Runs on | Purpose |
|---|---|---|
| `node/edge_guard.sh` | relay or exit | Rate and connection limits per source in its own nftables table. `MODE=observe` only counts; `enforce` removes itself unless confirmed with `persist`. |
| `node/egress_guard.sh` | exit | Stops customers from sending mail spam and scans through the exit. Print, observe, apply, remove. |
| `node/ssh_harden.sh` | any host | Key-only SSH with an automatic undo timer. Needs `confirm` from a second session. |
| `relay/dnat.sh` | relay | Dedicated nftables DNAT table plus boot unit. `DRYRUN=1` prints the candidate, a diff, and an `nft -c` check without applying. |
| `node/bptest.sh` | relay and exit | Temporary BackPack L3 link as a transient unit with a fixed lifetime, for measurement. |
| `node/bplink.sh` | relay and exit | Persistent BackPack L3 link. The shared token is read from stdin. |
| `relay/gretest.sh` | exit and relays | Temporary GRE and SIT/6to4 links that remove themselves; measures what a provider really passes. |
| `relay/iran_mirror.sh` | in-country relay | Measures domestic Ubuntu mirrors, backs up the sources file, switches, and restores it if `apt-get update` fails. |
| `node/apt_upgrade_safe.sh` | any host | Detached upgrade with Docker packages held, configs kept, no automatic restarts or reboot. Prints the SSH listener ports and `dpkg --audit` before/after and warns about a bootloader device that does not exist. |
| `local/reboot_verify.sh` | operator workstation | Reboots one host, waits for a new `boot_id`, then prints failed units, inactive enabled tunnel/DNAT units, NAT tables, forwarding, and containers. |
| `node/nettest.sh` | exit | Public 100 MB test file for a provider's support team, auto-removed after 72 hours. Use only in an approved window. |
| `local/bp_matrix.sh` | operator workstation | Measures many temporary xDi links, forward or reverse, one at a time, then removes them. |
| `panel/node_edit.sh` | operator workstation -> panel host | Changes one node's address, port, stored certificate or timeouts through the panel's own API; only that node reconnects. |
| `node/node_cert.sh` | node host | New self-signed node certificate for a new IP (old pair kept), restarts the node; store the new certificate in the panel. |
| `relay/greunit.sh` | relay and exit | Persistent GRE link as a oneshot unit (one run per end); pair with `relay/dnat.sh`. |
| `panel/scheduled_panel_update.sh` | panel host | Updates only the panel container: database dump, pull, recreate, health check (HTTP plus same number of connected nodes), automatic image rollback. MySQL or PostgreSQL; run now or from a one-shot timer. |
| `node/host_tune.sh` | exit or relay | Audits (default) or applies (`APPLY=1`) BBR+fq, conntrack limits with early module load, and RPS/RFS on single-queue NICs. Nothing restarts; every file it writes is new and removable. |
| `panel/blocklist.sh` | panel host | Persistent source-IP blocklist in its own nftables table (`ACTION` = `list`, `add` or `del`). |
| `relay/bot_panel_proxy.sh` | in-country server | Password-protected HTTP(S) proxy, open only to the bot's IP, so a sales bot abroad can reach panels hosted in the country (`ACTION` = install, allow, rotate, status, remove). |

## Rules

- Stay read-only until the operator approves a change, and state the rollback first.
- Never pass tokens as arguments; the scripts that need one read it from a file or stdin.
- After any change, verify real data flow (`node/realuse.sh` on the exit), not only unit status.
- Treat the thresholds in script comments as `operator-observed` examples, not universal values.

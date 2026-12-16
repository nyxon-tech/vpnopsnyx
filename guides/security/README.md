# Security Runbooks

For the operator of a VPN fleet, "security" is four different problems. Pick the file by what is happening.

| Situation | Read |
|---|---|
| Traffic spike, packet flood, users drop in waves, "are we under DDoS?" | [ddos.md](ddos.md) |
| New server, yearly review, password logins still open | [hardening.md](hardening.md) |
| Write or review firewall rules without locking yourself out | [firewall.md](firewall.md) |
| A server or panel was broken into, a key leaked, a provider sent an abuse ticket | [incident-response.md](incident-response.md) |
| Who fails to log in to the panel, blocking one address | [`scripts/panel/auth_failures.sh`](../../scripts/panel/auth_failures.sh), [`scripts/panel/blocklist.sh`](../../scripts/panel/blocklist.sh), [pasarguard.md](../../references/pasarguard.md) §17 |

## Tools in this repository

| Script | Changes anything? | Use |
|---|---|---|
| [`scripts/node/security_audit.sh`](../../scripts/node/security_audit.sh) | no | PASS/WARN/INFO survey: SSH, accounts, public listeners, firewall, updates, readable secret files, signs of a break-in |
| [`scripts/node/ddos_triage.sh`](../../scripts/node/ddos_triage.sh) | no | Packet rate, half-open connections, conntrack, top sources, with hints |
| [`scripts/node/ssh_harden.sh`](../../scripts/node/ssh_harden.sh) | `MODE=apply` | Key-only SSH, undone by itself unless confirmed |
| [`scripts/node/edge_guard.sh`](../../scripts/node/edge_guard.sh) | `MODE=observe`, `enforce`, `persist` | Per-source connection and packet limits, with a counting-only mode |
| [`scripts/node/egress_guard.sh`](../../scripts/node/egress_guard.sh) | `MODE=observe`, `apply` | Keeps an exit from scanning private ranges or sending spam |

## The five controls that matter most

In this order. Each one closes more real incidents than everything below it.

1. **Keys only on SSH.** A public server with password login collects thousands of guesses a day
   (`operator-observed`: 3,000 to 50,000 per server per day). One weak password ends the business.
2. **The panel is not open to the whole internet.** Put it behind a relay, a VPN or an allowlist, with a long
   random path and unique admin passwords. Check failed logins weekly.
3. **Databases and Docker APIs listen on loopback.** A published Docker port ignores UFW: see [firewall.md](firewall.md).
4. **Exits accept user ports only from relays**, when every customer comes through relays. An attacker who does not
   know the exit address, and cannot reach it when he does, has nothing to flood.
5. **A backup that was restored once**, stored off the server: [backup.md](../server/backup.md).

## Rules for the agent

- Audit first, propose second, change only after a yes. Say who could be disconnected and how to undo it.
- Never block an address before checking whether it is one of the operator's relays, a monitoring probe, the bot server,
  or a mobile carrier gateway. One wrong block is a bigger outage than most attacks.
- Use a timed undo for every firewall or SSH change, and test from a second session before you confirm.
- Source addresses, key comments and file paths in the audit output are private. Summarise them; do not paste them into
  a public issue.

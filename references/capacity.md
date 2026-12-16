# Capacity, performance and cost

## Contents
1. The one-line snapshot
2. CPU steal (the noisy-neighbour problem)
3. Bandwidth ceilings under load
4. Per-connection speed through a relay
5. Peak hours
6. RAM: tunnel processes and OOM
7. conntrack on DNAT relays
8. Retransmits and loss
9. Traffic volume and quotas
10. Splitting one location across two exits
11. Relay headroom and exit assignment
12. Relay quota exhaustion and single-relay dependency
13. Host tuning baseline: BBR, conntrack on every exit, RPS, and reading the survey
14. Judging a new split
15. Giving weight to an exit, and what moves when you change a relay
16. TCP orphans and frozen relays

## 1. The one-line snapshot

`scripts/node/health.sh` prints cores, CPU busy and steal, NIC rx/tx, retransmits, free download capacity, RAM,
disk, dead units and stopped containers. Run it on every server in
parallel, one call per host, and compare the lines side by side.

## 2. CPU steal

`steal` is CPU time the hypervisor gave to other tenants. Above ~10% sustained, Xray and the tunnels
slow down, and health checks start timing out (`DeadlineExceeded` in node logs). Collect evidence for a
provider ticket:
- the share of steal since boot (`/proc/stat`), three live 20 s samples, and load (`scripts/node/steal.sh`);
- daily averages and the worst 10-minute window from the sar archive (same script). In
  `sar -u`, `%steal` is column 7 and `%idle` is column 8.
Also look for other admins' containers burning CPU on the same box (`docker stats`). One of them took
119% CPU on a 4-core node that was also suffering 50–70% steal.

Steal does not follow your own load. A panel host showed 50 to 72% for more than a day while it moved only 60
Mbit, and every bot call slowed down (`incidents.md` 106). Put the traffic figure beside the steal figure in the
ticket: it proves that the load is not yours.

## 3. Bandwidth ceilings under load

Download 25–50 MB from `speed.cloudflare.com/__down?bytes=N` **on the node while it serves users**.
Headroom is what is left. If headroom collapses while user traffic sits at a round number (100, 200,
250 Mbit/s), the port is capped or throttled. Signs of a host-side throttle: throughput pinned to an
exact value, TCP retransmits of 5% or more, ICMP loss even to a nearby anycast address, and a sudden
drop in daily volume right after the monthly usage crosses some threshold. Show the evidence to the
provider, or replace the server.

## 4. Per-connection speed through a relay

Ride the Reality fallback, so no user credentials are needed:
```bash
curl -s -m 25 --resolve speed.cloudflare.com:PORT:RELAY_IP -o /dev/null -w '%{speed_download}\n' \
  "https://speed.cloudflare.com:PORT/__down?bytes=10000000"
# upload: head -c 10000000 /dev/zero | curl … -X POST --data-binary @- "https://speed.cloudflare.com:PORT/__up"
```
Run it from an in-country server, for each relay × location. As a rough guide from one fleet: 40–60
Mbit/s per connection is good, 5–10 is noticeably slow, and under 1 is broken for video. Compare with
the node's own headroom to locate the bottleneck (relay, tunnel, or exit).

## 5. Peak hours

The evening peak is the customers' evening, not yours. In Iran it runs about 19:30–00:30 local (16:00–21:00 UTC); measure it for other countries. Plan any risky change outside
that window. Size nodes for peak: in one fleet a 2-core exit ran at 35% CPU on ~105 Mbit/s, while a
2-core node with more connections sat at 66–75% CPU, which is the point to upgrade.

## 6. RAM: tunnel processes and OOM

- Backhaul clients with 4 MiB mux buffers grew to ~1–2 GB each after reconnect storms, and the kernel
  OOM-killed them. With 1 MiB buffers and a swap cushion, RSS stayed under ~300 MB.
- On relays, compare users with tunnel connections per tunnel (`scripts/relay/relay_conns.sh`). A pool several times
  larger than the user count is left over from a reconnect burst; a coordinated restart reclaims it.
- `unacc` memory (RAM owned by no process, cache or slab) over 1 GB usually means the hypervisor
  ballooned it back (`health.sh`).

## 7. conntrack on DNAT relays

Every forwarded user flow lives in conntrack. With the default 5-day established timeout, dead mobile
flows filled a 262k table in about 2 days. Use `nf_conntrack_max = 1048576` and
`nf_conntrack_tcp_timeout_established = 10800`, and watch `nf_conntrack_count`.

**The limits silently reset after a reboot.** `sysctl.d` runs before the `nf_conntrack` module loads,
so the conntrack lines are skipped and the kernel default applies: 8192 entries and a 5-day timeout on a
1 GB relay. One such relay filled its table after a provider reboot (`nf_conntrack: table full, dropping
packet` in `dmesg`), and every tunnel through it showed 40–60% loss at peak while the units stayed healthy.
Fix: load the module at boot (`/etc/modules-load.d/conntrack.conf`) and re-apply the sysctl file from the
DNAT unit (`ExecStartPost`), which `scripts/relay/dnat.sh` now does. Size the table to RAM (~300 bytes per
entry; `dnat.sh` uses 64k per GB, capped at 1M) and check `nf_conntrack_max` after every relay reboot.

## 8. Retransmits and loss

`/proc/net/snmp` RetransSegs/OutSegs over a 5 s window: about 1% is normal, 5% or more means trouble
on that path or host. ICMP loss toward a nearby anycast address (1.1.1.1) that is not zero points at
the host or its uplink, not at the censor.

## 9. Traffic volume and quotas

- Relay NICs see each user byte twice. Typical numbers: 2–3 TB/day per relay, 70–80 TB/month.
- In-country DCs often have monthly caps, and hitting one takes the relay offline mid-evening. Track
  daily volume (`sar -n DEV`, `vnstat -d`) against the cap and drop that relay from some DNS names
  before it runs out.
- Foreign clouds often include ~20 TB/month and charge per TB after that. A foreign gateway hop doubles
  that server's volume, so estimate it before proposing one.

## 10. Splitting one location across two exits

Assign relays to exits (relays A and B → exit 1, relay C → exit 2) rather than trying to balance
inside one relay. Check that each relay can actually reach its exit, and keep checking: a direct DNAT
path can get the exit IP blacklisted after hours of heavy traffic (`iran-filtering.md`). A reverse
tunnel from the second exit into one relay is the most robust way to split.

Splitting inside one relay with a weighted map also works and allows finer steps, at the price of a hidden failure
mode: one dead leg breaks exactly its share. Use it with a per-leg check (section 15, `tunnels.md` §22 and §23).

`operator-observed`, October 2026: one exit carried a whole location (~15,000 connections, load 4.8 on 4 cores)
through two relays while its sibling exit sat idle. Re-pointing only the second relay's DNAT for the
location port to the idle exit (over an existing GRE link, no conntrack flush) split it 7,500 / 7,500
within minutes and the busy exit fell to load 2.7. An exit shared by two brands needs the same check:
one 4-core exit serving ~3,000 users of one brand and ~7,700 of the other ran at 70% CPU before the
evening peak.

## 11. Relay Headroom And Exit Assignment

Measure free relay bandwidth at peak, not only interface capacity. In one observed
fleet, a relay carrying roughly 360 Mbit/s with about 90 Mbit/s download headroom
slowed every location. Moving the heaviest DNS name to a less-loaded relay restored
headroom. These values are fleet-specific; use current peak measurements and leave a
documented safety margin.

Where possible, assign relays deliberately across different exit IPs. This divides
CPU and connection load and limits the effect of an exit-IP block. Do not call a
relay move successful until per-relay traffic and client data paths are rechecked.

If an exit is slow to several independent destinations and also shows packet loss
and high TCP retransmission locally, treat the exit/provider path as the likely
bottleneck. Preserve timestamped evidence, open a provider ticket, or replace the
host; moving relays cannot repair a universally degraded exit upstream.

## 12. Relay Quota Exhaustion And Single-Relay Dependency

`operator-observed`. A relay that the provider sells with a monthly traffic quota simply goes dark when
the quota runs out: no ping and no SSH from anywhere, so it looks like a datacenter outage. Every
location that depends only on that relay drops at once. After the top-up, tunnel clients that backed off
for hours may need a restart to reconnect immediately.

- Track each relay's quota burn like any other capacity metric and warn days ahead.
- **Two relays can run out on the same morning.** Both relays of one fleet went dark within hours of
  each other, and for a while every location hung on whichever one came back first. Stagger the
  quota sizes or renewal dates so the relays do not empty together. When one goes dark, add the other
  to the affected names before deleting the dead record, so no name is ever left without an address.
- List the locations that have exactly one working relay; they are the ones a quota or DC event takes
  down. Adding a second relay of a *different* path type (for example a reverse xDi link next to a
  reverse backhaul tunnel) protects against both quota and filtering events.
- Every xDi link a relay terminates costs CPU. A 4-core relay terminating three busy links reached
  ~65% CPU at ~260 Mbit; a 1-core relay saturated (0 free download, 60% ping loss) after one more busy
  location was added, which slowed the other locations on it. Rebalance by moving a location that has a
  healthy alternative relay, not by removing the newest one.

## 13. Host Tuning Baseline: BBR, Conntrack On Every Exit, RPS, And Reading The Survey

`operator-observed`, November 2026. Bad ping on a fleet whose services were all "connected" came from the
hosts, not the tunnels. `scripts/node/host_tune.sh` audits all three items (read-only by default) and
applies the missing ones without restarting anything.

- **BBR + fq** on every exit and relay (`/etc/sysctl.d/98-bbr.conf` plus `tcp_bbr` in
  `/etc/modules-load.d/`). A host that was rebuilt or rebooted can fall back to `cubic`; compare
  `sysctl net.ipv4.tcp_congestion_control` fleet-wide after any reboot.
- **conntrack on exits too, not only on DNAT relays (§7).** An exit with the 5-day established timeout and a
  65k table reached 85% and logged `table full, dropping packet`; new connections were dropped while every
  unit looked healthy. Set `nf_conntrack_max` to at least 262144 and the established timeout to ~7200 s.
  **A sysctl file is not proof**: one host had a 3-hour timeout in a file and the 5-day default live,
  because `nf_conntrack` loaded after `sysctl` ran. Load the module early
  (`/etc/modules-load.d/nf_conntrack.conf`) and always compare the live value with the file.
- **Single-queue NICs on multi-core hosts.** A 2-core exit showed 34–50% system CPU, ~60k context
  switches per second and all softirq on core 0. `rps_cpus` set to all cores plus
  `net.core.rps_sock_flow_entries` (RFS) spreads it. Use a oneshot unit; the script must end with
  `exit 0`, or the unit fails when the last loop iteration skips a device.
- **Reading the survey.** Judge a host by `idle`, `steal` and the CPU pressure (PSI `some avg60`), not by
  Mbit alone: a 4-core host at 100 Mbit with 48–50% steal and 35% pressure was worse off than an 8-core host
  at 360 Mbit. Steal above ~15% means the provider is overselling the host: moving load or changing
  provider helps, a resize does not. A relay can also be the bottleneck: one in-country relay sat at 41%
  pressure with 18% steal.
- **Upgrade order that follows from this:** (1) 2-core exits that carry real users (resize to 4 cores);
  (2) hosts with steal >40% (change provider or host); (3) the busiest exit (more cores, or change the
  relay weights so an idle sibling exit takes more of the share); (4) relays with pressure above ~35%.
  Idle exits (idle 85%+) are capacity you already pay for: shift DNAT weights to them before buying.
- **A low reading needs a reason.** One exit suddenly showed 5 Mbit and 60 established connections while
  its siblings were busy. Do not call that "no users" until the relay-to-exit link, the DNS names that
  carry the location and the panel's node status have been checked (this one was still unexplained when
  the note was written).

## 14. Judging A New Split, And Small-Host Housekeeping

- A new exit linked to only one of several relays in DNS gets only that relay's fraction of its configured
  share. Compute the effective split across all relays before judging it.
- Right after a weight change, MB per connection on the new exit looks far lower only because its
  connections are young. Compare after 10 to 30 minutes, or compare connections of similar age.
- `ss` on a DNAT relay shows almost none of the user flows; count them in conntrack, or on the exits grouped
  by relay address.
- Switching to BBR and `fq` live keeps existing flows on the old algorithm and the NIC on its old queue
  discipline until a reboot or `tc qdisc replace dev IFACE root fq`.
- Disk pressure on a small host: save a tail of container logs and truncate them, vacuum and cap the journal,
  clear the package cache, add size-limited rotation, and on a build host prune only unused build cache.
  Re-check the growth rate the same day.

## 15. Giving Weight To An Exit, And What Moves When You Change A Relay

`operator-observed`, December 2026, six exits added to four live locations.

**Before an exit gets weight**, from **each** relay that will use it:

1. Reach: 10 of 10 data probes through that leg alone.
2. Throughput: one stream and four streams, three times each, next to a leg that is already live. A leg below about half
   of its siblings does not go in. One exit passed step 1 at 10/10 and then gave 1 to 12 Mbit where its siblings gave 40
   to 54 (`incidents.md` 99).
3. Headroom at the evening peak, not at noon. Evening speeds were 2 to 5 times lower on the same legs, so compare
   only readings of the same hour.

One relay's single-stream and four-stream results, as an example of the spread:

| Exit region | 1 stream, Mbit/s | 4 streams, Mbit/s |
|---|---|---|
| Central Europe | about 270 | about 1050 |
| Northern Europe | 150 to 215 | 820 to 860 |
| US East | 115 | 447 |
| South-East Asia | 77 | 290 |

**Steps.** Start at 10 to 30%, watch for an hour, then raise by 10 to 15 points (40, 55, 65%). The new exit's CPU rises
within minutes (58 to 83% in one step). The old exits fall only after one or two hours, because open connections stay.
Judge the old exit by hourly volume: it fell from 172 to 107 GB.

**Effective share.** The share on one relay is not the share of the location. With equal relays, effective share =
the sum of each relay's share divided by the number of relays in DNS. An exit at 60% on two relays and 100% on a third
still gets about 73%.

**Before a relay leaves a name**, write the table for "this relay is out" and for "this relay is out and one more
dies". If the second case puts a relay above its known ceiling, add a relay first. After an offload the freed traffic went
to the sibling that was already busier (+180 Mbit) and not to the idle one (+74 Mbit): resolvers and clients choose, you do
not. Measure each receiver again after 30 minutes and after a few hours. A relay that is in no name at all still gets
users with cached or hand-written addresses.

**Find the user of a full port before buying.** Sum traffic per listening port, not per host. On one saturated exit the
VPN's inbound was 12% and another tenant 40% (`incidents.md` 108).

```bash
# cumulative bytes per local port of open TCP connections (a share, not a rate)
ss -tinH state established | awk 'NR%2{n=split($3,a,":"); p=a[n]; next}
  {for(i=1;i<=NF;i++) if($i ~ /^bytes_(acked|received):/){split($i,b,":"); s[p]+=b[2]}}
  END{for(p in s) printf "%s %.1f MB\n", p, s[p]/1e6}' | sort -k2 -nr | head
```

**Small exits.** 2-core exits ran out at 57 to 73 Mbit with 88 to 100% CPU on resold hosts with 18 to 24% steal. A 6-core
shared exit at 96% CPU with its swap full gave 3 to 5 Mbit per stream while an unloaded sibling gave 16 to 21. Use such
hosts for redundancy at 10 to 15%, not for capacity.

**Numbers that look like an attack and are not.** About 1,200 half-open connections from mobile ranges on a relay, and
about 3,500 from the fleet's own relays on an exit, were normal at peak. Compare with the same hour of another day and
look at the source ranges before enabling a filter.

## 16. TCP Orphans And Frozen Relays

A relay that terminates tunnels in user space (a reverse tunnel server) owns the users' TCP sockets. A DNAT relay does
not, and this section does not apply to it.

**Signature.** `TCP: too many orphaned sockets` in the kernel log, connections reset while services are `active`, users
moving to the other relays.

```bash
journalctl -k --since -1h | grep -c 'too many orphaned sockets'
sysctl net.ipv4.tcp_max_orphans net.ipv4.tcp_mem
awk '/^TCP:/{print}' /proc/net/sockstat            # orphan N, mem N (pages)
```

Above `tcp_max_orphans` the kernel resets orphaned connections at once. The kernel documentation allows raising the
limit and warns that each orphan can hold up to about 64 KB of memory that cannot be swapped, so size it to the RAM.
On a relay with 8 GB these values stopped the messages:

```text
net.ipv4.tcp_max_orphans = 131072
net.ipv4.tcp_mem = 262144 393216 524288
```

`tcp_mem` counts pages, so with 4 KB pages this is 1, 1.5 and 2 GB. Do not copy it to a 2 GB host. Impact: none on open
connections. Rollback: write the old values back. It is relief, not capacity: the relay also ran at 93% CPU, and load had
to move away.

**A frozen virtual machine** looks different: a gap with no log lines at all, then every timer firing in the same second,
and an unchanged boot time. Nothing inside the machine can cause or fix that. Check `journalctl --since ... --until ...`
for the gap and send the two timestamps to the provider.

**Which relay is sick?** Put the traffic graphs of all siblings side by side. The sick one drops, the others rise at the
same minute. The one users complain about may only be the one that took the load.

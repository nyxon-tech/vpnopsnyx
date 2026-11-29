# Sanitized Field Observations - November 2026

## Scope And Trust

Continuation of `field-observations-2026-10.md`: several small fleets with in-country relays and
foreign exits. Names, addresses, domains, providers and tokens are removed. Everything here is
`operator-observed`, from single environments, and mostly short measurements. Treat the numbers as
examples, not as expected results; re-test on your own path.

## Transports

- On one candidate relay, BackPack `wsmux` 1.8.5 gave the best result for real traffic among the
  transports tried. The 2.0.0 release was unstable on another busy relay.
- On a ~104 ms path, short-lived test tunnels measured (4 / 16 parallel streams, Mbit/s): `wsmux`
  1.8.5 about 500-580 / 880-900; 2.0.0 `tcpmux` and `wssmux` about 60-110 / 300-420; no tunnel about
  470-530 / 580. Moving the live tunnels to `wsmux` 1.8.5 restored sessions without errors; user speed
  was not yet confirmed.
- A `tcpmux` benchmark with default settings was badly unfair (single-digit to low double-digit
  Mbit/s). Set the multiplexing options on both ends before comparing it with `wsmux`.
- On one hosting network a plain GRE link answered ping with no loss but carried no TCP data, even with
  a clamped MSS. A new port used for a plain DNAT test never reached the relay interface. Only a data
  test proves a path.
- Compare a suspect new transport with a hand-built control of the previous version on the same path.
  One menu-built test was inconclusive because the path itself lost 35-45% of packets.

## Operating Tunnels

- Change tunnel options such as `accept_udp` on both ends. During one such change, slow connection
  setup (several seconds) was first blamed on the option; the real cause was a relay-side tunnel server
  stuck after repeated client restarts. Restarting that one relay unit fixed it (see incident 79).
- A tunnel monitor service shipped with the tool revived units that had been stopped on purpose.
  Disable the monitor, or use unit names it does not manage, before retiring a tunnel.
- Large per-connection buffers on a small relay (4 GB, several tunnels, 32 MB socket buffers) caused
  memory starvation: under 300 MB available, swap in use, thousands of kernel `TCP: out of memory`
  messages a day and a very high load. Smaller buffers (4 MB) and a smaller channel size freed about
  2 GB; the follow-up window was only minutes.

## Capacity And Balancing

- Users do not move to a new sibling exit by themselves. A 4-core exit ran near 96% CPU while its
  sibling, present in the same user groups, ran near 53% with about half the traffic.
- Closing the busy exit's user ports on the relay for 5 minutes moved connections to the sibling; a
  few minutes after restore both exits ran between roughly 65% and 85% CPU. The total connection count
  was lower afterwards (night time or users not yet back: not verified), and whether the new split
  lasts was not verified.
- Turning on RPS on a busy 8-core relay with 4 receive queues evened out the per-core load but raised
  total softirq time; idle CPU barely changed at about 1 Gbit/s. It is not a substitute for a second
  relay. A value written to `/sys` is lost at reboot.
- An admin dashboard left open in a browser polled the panel every few seconds and, with more than ten
  thousand users, held one core of a panel-plus-exit host near 90%. Check the panel container and its
  access log before blaming capacity.

## Moving Servers

- A server cloned from a snapshot started the same tunnel clients with the same tokens and took over
  the tunnels at once, while the panel still pointed to the old address. Plan the node address and
  certificate change before booting the clone.
- A streamed database copy failed silently once; the database container initialized an empty database
  and the panel started with no users. Count the users on the new host before starting the panel.
- After an attack, one exit provider's protection blocked outbound TCP to other providers while ping
  and inbound connections still worked, so a panel on that host lost its nodes.

## Operator Mistakes Worth Avoiding

- A safety check that read the public address through the system proxy passed while SSH connected
  directly from the operator's own address. The check must use the same network path as the tool it
  protects.
- A live relay was taken for a spare test server and received load tests. Confirm a server's role from
  the inventory and its listening services before testing on it.
- Dense ICMP probes showed loss that may be rate limiting. Confirm loss with a data test.

## Recipe: Timed Block Of One Location On A Relay

Disruptive: every user on these ports is disconnected. Use only with explicit operator approval.
Leave the panel and subscription ports out of the list. No tunnel is restarted.

```bash
PORTS=PORT1,PORT2
RULE="INPUT -p tcp -m multiport --dports $PORTS -j REJECT --reject-with tcp-reset"
# schedule the removal first, so a lost SSH session cannot leave the block in place
systemd-run --unit=timed-unblock --on-active=300 --timer-property=AccuracySec=1s \
  /bin/sh -c "while $(command -v iptables) -D $RULE 2>/dev/null; do :; done" || exit 1
iptables -I $RULE
for p in $(echo "$PORTS" | tr , ' '); do ss -K state established "( sport = :$p )" >/dev/null; done
```

Check before: no rule with these ports already exists. Verify after the timer: `iptables -S INPUT`
shows no rule, and a data test succeeds on every port. Early rollback: run the same
`iptables -D $RULE`.

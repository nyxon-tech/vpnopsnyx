# Sanitized Field Observations - December 2026 (Addendum)

## Scope And Trust

Addendum to `field-observations-2026-12.md`, covering 1 to 16 December 2026 on a different small fleet. Names, addresses,
domains, providers, ports and tokens are removed. Everything here is `operator-observed`, from one environment, and mostly
short measurements. Treat the numbers as examples, not as expected results; re-test on your own path.

## Tunnels

- **A mass upgrade of tunnel software was rolled back the same night.** All reverse `wsmux` tunnels of three relays were
  moved to BackPack 2.0.0 in one go. Users reported a slow in-app ping, and the busiest exit's health check failed under
  the new connection pool; its watchdog kept restarting it. With the 2.0.0 default pool (about 33 connections) a client
  passed no data under load; a pool of 256 on the client side was required. Move one tunnel at a time, in the evening
  peak, with a before/after latency baseline. Tools that read or write the old config directory (tunnel builders,
  watchdogs, failover scripts) keep assuming the old binary and silently disagree with the moved tunnels.
- **`accept_udp = true` on a `wsmux` tunnel (v1.8.4) leaked connections.** About 600 new connections per minute until
  all source ports were in use. The health watchdog did not see it, because its probe still passed. With
  `accept_udp = false` on both ends the count stayed at about 40. UDP then does not cross that path; carry UDP over GRE.
- **A watchdog can be blind to the path that carries the users.** After the users of one relay moved to GRE, the
  watchdog still probed `wsmux` health ports that were mostly not listening, so the GRE path had no health check at
  all. Monitor the leg that carries the user bytes.
- **A port can ride inside another tunnel's session.** A node's port had been added to the port list of a different
  tunnel and travelled inside that tunnel's control channel. Moving the node would have cut it. Before moving a node,
  search every tunnel config on every relay for its port; give the node its own session; the shared one restarts
  briefly.

## Capacity And Providers

- **Peak, not midday.** A 4-core exit with four node containers showed 5 to 17% idle and a load of 14 to 19 at the
  evening peak, with 45,000 to 49,000 established connections; at midday it looked healthy. Moving one container to an
  8-core exit with headroom was the fix. Judge an exit at the peak.
- **Address blocks of one provider differ in latency to the country.** A new exit measured 80 to 90 ms to the country;
  another address block of the same provider gave about 42 ms. Ask for a new address before building tunnels on it.
- **A small ping hides loss.** A path with 8 to 10% loss at 1300 bytes and none for small packets made panel nodes
  report "connection lost" and recover every minute, while the tunnels kept carrying users. In the opposite direction,
  ICMP from an exit to a relay lost 100% while the tunnel carried about a thousand connections: never use plain ICMP
  as the health test of a tunnel.

## Panel Moves

- **`docker stop` does not survive a reboot.** The old panel container had `restart=always`; after a reboot of the old
  host it came back, crash-looped, and stopped xray on every node each cycle ("all nodes' cores have been stopped").
  When retiring a panel also run `docker update --restart=no`, and never run two panels against the same nodes.
- **Move through the backup, not the network.** Copying data off a lossy host ran at about 0.3 MB/s. The messenger-bot
  backup was far faster; a `pg_dump` sent in parts must be joined with `cat`, it is not a multi-volume 7z archive.
- **A location with no users after a build** was a test user outside the location's group, not a tunnel fault: grant the
  test user the group before testing.

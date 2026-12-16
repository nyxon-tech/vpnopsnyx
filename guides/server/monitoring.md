# Monitoring Runbook

Monitor what the customer feels, from where the customer is. Most missed outages in a relay fleet happened while every service said `active`.

## 1. Four layers, and what each one cannot see

| Layer | Check | Blind to |
|---|---|---|
| Host | CPU, steal, memory, disk, traffic, quota | filtering, dead tunnels |
| Service | unit active, port listens, container healthy | a process that runs and forwards nothing |
| Path | from an in-country probe through relay and tunnel to the exit, with real bytes | login problems, one carrier being filtered |
| Users | connections and bytes per location compared with the same hour yesterday | new problems during quiet hours |

Alarm on path and users. Use host and service to explain the alarm.

## 2. Probes

- At least two probes in the country, in different datacenters. A relay does not test itself.
- Test every advertised relay address on every location port, 20 tries for a location that is split over several exits: one dead leg out of three passes a
  single try two times out of three.
- Measure bytes (a page or a fixed file), not only the connection. A path can connect and stop after 15 KB, or carry 2 Mbit.
- Keep one probe abroad, to separate "the server is down" from "the country cannot reach it".

```bash
ssh PROBE 'TRIES=20 bash -s' < scripts/relay/data_matrix.sh
```

## 3. Reading alarms

| Alarm | Often means | Confirm |
|---|---|---|
| Exit unreachable from all relays | its public address is filtered. Users on a tunnel to it may be fine | test the advertised relay ports before touching DNS |
| Exit unreachable from one relay | this relay-exit pair is filtered, or that relay's tunnel died | [tunnels.md](../../references/tunnels.md) §19 to §21 |
| Port stopped listening | a core stopped, or somebody removed the inbound on purpose | the change log, the panel |
| Traffic of a relay halves, another rises | short loss of the relay's international path; clients moved | the same minute in the relay's tunnel log |
| Everything through one relay red, relay itself green | quota or the provider's uplink | provider panel |
| A hundred alarms in one minute | the probe lost its own network | the probe's other targets |

## 4. Alarms people still read

- Alarm after two or three failed rounds, from two probes. Send the recovery too.
- One message per cause: group by relay or exit instead of one message per port.
- Ignore random high ports; keep a list of the ports that matter.
- Three levels: wakes you up (a location has no working relay), today (one relay of two is down), this week (disk, certificate, quota).
- A silenced alarm has an end date.

## 5. Tools

| Tool | Good for | Note |
|---|---|---|
| [Uptime Kuma](https://github.com/louislam/uptime-kuma) | simple checks, status page, push monitors for backups | run it on a probe, not on the panel host |
| [Beszel](https://github.com/henrygd/beszel) | light host graphs for many small servers | agent on each host |
| [Netdata](https://github.com/netdata/netdata) | per-second detail on one host | heavy on a 1 GB relay |
| Prometheus, [node_exporter](https://github.com/prometheus/node_exporter), [blackbox_exporter](https://github.com/prometheus/blackbox_exporter), Grafana | history, own rules | blackbox on the in-country probe gives the path layer |
| A fleet panel with an API | one request for state, history and playbooks | [SKILL.md](../../SKILL.md), Live Fleet Data |

Bind exporters and dashboards to loopback or a tunnel address. Node metrics open to the internet tell an attacker everything about the fleet.

## 6. The least that works

One small server in the country and one abroad. Cron every five minutes on the in-country probe, state in a file, message only on change:

```bash
#!/bin/bash
# targets.txt: "name relay_ip port" per line. TG_TOKEN and TG_CHAT come from a mode-600 file.
. /root/.probe.env; mkdir -p /var/lib/probe
while read -r name ip port; do
  ok=0; for _ in 1 2 3 4 5; do
    c=$(curl -sk -m 6 --resolve "www.cloudflare.com:$port:$ip" -o /dev/null -w '%{http_code}' "https://www.cloudflare.com:$port/"); [ "$c" != 000 ] && ok=$((ok+1))
  done
  now=up; [ "$ok" -lt 3 ] && now=down; f="/var/lib/probe/$name-$ip-$port"; old=$(cat "$f" 2>/dev/null || echo up)
  if [ "$now" != "$old" ]; then
    curl -s -m 15 -K - -d chat_id="$TG_CHAT" --data-urlencode text="$name via $ip:$port is $now ($ok/5)" >/dev/null \
      <<<"url = \"https://api.telegram.org/bot$TG_TOKEN/sendMessage\""
  fi; echo "$now" > "$f"
done < /root/targets.txt
```

The token goes to `curl` through stdin so that it never shows in `ps`. Telegram is filtered in the country: send through a proxy (`-x`), or let the
probe write its state to the server abroad and alarm from there. Replace `www.cloudflare.com` with the SNI your inbound falls back to.

## 7. Alarms that failed when they were needed

- The monitor shared the panel's host and died with it. Put it at another provider and on another account.
- A quota warning never arrived because the messenger answered "chat not found". Send a test alarm every week.
- A node that says nothing (no logs, no usage) needs its own alarm. A server can lose its network while its uptime grows.
- A health check that only opens the login page stays green while a feature is off. Test one real operation.
- Do not test through your own proxy or VPN: it measures another path.
- "Exit blacklisted" is not an outage. Judge a location by its advertised relay ports, from an in-country host that is
  not a relay.

# DaggerConnect Runbook

A reverse tunnel with a paid licence key. The public repository holds an installer and a launcher, not the source of the core.

| | |
|---|---|
| Source | https://github.com/itsFLoKi/DaggerConnect |
| Trust | `third-party`, `community`, `unverified`. No licence file. The core is a closed binary that the launcher downloads at run time |
| Upstream activity | last push 2026-11-26, launcher release v1.4.1, checked 2026-12-16. The README badge says 3.0.0: do not rely on it |
| Choose it when | you already own a licence and it passes where the open tools fail |
| Do not choose it when | an open tool works. Start with [backpack.md](backpack.md), [wattunnel.md](wattunnel.md) or [frp.md](frp.md) |

Costs of a closed core: you cannot review it, the server runs it as root, the `psk` field is the licence key, and each restart can fetch another
core version unless you pin it. Use a host that holds nothing else of value.

## 1. Facts, read from `setup.sh`

| Item | Value |
|---|---|
| Launcher | `/usr/local/bin/DaggerLauncher` |
| Config | `/etc/DaggerConnect/LABEL.json` (YAML also works), contains the key |
| TLS files made by the installer | `/etc/daggerconnect/tls/` (lower case, another directory) |
| Unit | `/etc/systemd/system/LABEL.service`: the name you typed, without a prefix |
| Core choice | `Environment=DC_CHANNEL=` and `Environment=DC_VERSION=` in the unit. Default `latest` |
| Logs | `journalctl -u LABEL` (identifier `DaggerConnect`) |
| Roles | `server` on the relay, `client` on the exit |
| Transports | `tcp`, `ws`, `wss`, `http`, `https`, `quantum`, `tun` |

Find every instance: `grep -l DaggerLauncher /etc/systemd/system/*.service`.

## 2. Install

```bash
curl -fsSLo setup.sh https://raw.githubusercontent.com/itsFLoKi/DaggerConnect/main/setup.sh
sha256sum setup.sh; less setup.sh          # about 3,900 lines; installs curl, python3, iptables, iproute2
bash setup.sh                              # run on a non-production host first
```

A missing launcher checksum is only reported, not refused. Record the hash of the launcher and of the downloaded core yourself.

## 3. Config for both ends

Relay:

```yaml
mode: server
transport: https
psk: "YOUR_LICENSE_KEY"
log_level: info
listeners:
  - addr: "0.0.0.0:443"
    transport: https
    cert_file: "/etc/DaggerConnect/certs/cert.pem"
    key_file: "/etc/DaggerConnect/certs/key.pem"
    ports:
      - "21001=21001"
advanced:
  auto_tune: true
  keepalive_sec: 5
  dead_timeout_sec: 25
```

Exit:

```yaml
mode: client
transport: https
psk: "YOUR_LICENSE_KEY"
log_level: info
paths:
  - transport: https
    addr: "203.0.113.10:443"
    retry_interval: 3
    dial_timeout: 10
advanced:
  auto_tune: true
  keepalive_sec: 5
  dead_timeout_sec: 25
```

A short port entry opens TCP **and** UDP. The optional `socks5` block has no login: bind it to `127.0.0.1` only.

Pin the core with a drop-in, then restart. Impact: this tunnel's users drop. Rollback: delete the drop-in and restart.

```ini
# /etc/systemd/system/LABEL.service.d/pin.conf
[Service]
Environment=DC_VERSION=THE_VERSION_YOU_TESTED
```

## 4. Verify

```bash
systemctl status LABEL --no-pager; journalctl -u LABEL -n 50 --no-pager; ss -Hltnup | grep -i dagger
for i in $(seq 20); do curl -sk -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.example.com:21001:203.0.113.10 https://www.example.com:21001/; done | sort | uniq -c
```

Run the loop from a third in-country server, for every port. Check reconnect after one restart, memory, and the result after 24 hours. Watch where the
process connects: `ss -tnp | grep -i dagger`.

## 5. Troubleshooting

| Symptom | Likely cause | Check | Fix |
|---|---|---|---|
| Unit stopped and does not restart | exit status 78 stops the restart loop on purpose (config or licence) | journal | correct the config or the key |
| Fails only after a restart | the launcher cannot download the core from the relay | journal, `curl` to GitHub | install while a path exists; pin the version |
| Changed behaviour without a change of yours | `DC_VERSION=latest` | unit environment | pin |
| Certificate renewal does not reach the tunnel | the hook in `/etc/letsencrypt/renewal-hooks/deploy` is missing | `ls` that directory | restore it, restart |

## 6. Rollback

`systemctl disable --now LABEL`, start the recorded old units, restore routes and firewall, and test the original path. Remove only the files that this
installer created: the unit, `/etc/DaggerConnect/LABEL.*`, and the TLS pair. Use a provider console if management routing changed.

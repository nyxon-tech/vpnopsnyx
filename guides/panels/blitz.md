# Blitz (Hysteria2 panel): deprecated

**Source:** https://github.com/ReturnFI/Blitz
**Trust:** `deprecated`, `community`. **Licence:** GPL-3.0.
**Upstream activity:** repository **archived**. Last release 2.5.3 (2026-06-11), last push 2026-11-24 (checked 2026-12-16).
**One line:** a single-server panel for Hysteria2. It gets no more fixes.

**Do not install it on a new server.** For Hysteria2 use [3x-ui](3x-ui.md), [S-UI](s-ui.md), [PasarGuard](pasarguard.md) or [Hiddify](hiddify.md).

## Keep an existing server alive while you move

| Item | Value |
|---|---|
| Dir | `/etc/hysteria` (config, users, scripts, Python environment) |
| Menu | `hys2` |
| Units | `hysteria-server`, `hysteria-auth`, `hysteria-webpanel`, `hysteria-scheduler`, `hysteria-normal-sub`, `hysteria-caddy`, `hysteria-ip-limit` |

```bash
systemctl --no-pager list-units 'hysteria-*'
journalctl -u hysteria-server -n 100 --no-pager
ss -lunp | grep -i hysteria
tar -czpf "/root/blitz-$(date +%Y%m%d).tgz" /etc/hysteria     # contains keys and passwords
```

1. Take a snapshot and the archive above. Copy both away.
2. Close the web panel to everyone but admins. Nobody will fix a hole in it.
3. **Do not run its update or install script again.** It can fetch parts that no longer match.
4. Build the new panel on another server. Create users with the same quota left and the same days left.
5. Give out new links. Old Hysteria2 links end with the old server, unless you keep the same name, port, password format and certificate pin.
6. Keep the old server for a week as rollback, then delete its data.

Hysteria2 is UDP. From Iran it often passes a short test and then stops: see [iran-filtering.md](../../references/iran-filtering.md#1-signature-table). Use the move to add a TCP protocol.

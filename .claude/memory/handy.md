# Handy (iPhone/iPad app for my Claude sessions)

- **Pieces:** the app is `yashanand1910/handy` (SwiftUI, XcodeGen; CI on `main` uploads to TestFlight). Its server is `agentd/` in dotfiles: one per dev machine, reached at `https://handy-<name>.yashanand.dev` through a Cloudflare tunnel. Details and the API are in `agentd/README.md`.
- **New machine:** `scripts/bootstrap <name>` sets up agentd and the tunnel. Elsewhere, run `AGENTD_NAME=<name> scripts/install.sh agentd`. Then add the machine in the app's Settings, using the same name.
- **Shared secrets come from the private image:** agentd's `token`, `apns.p8` and `apns.env`, and Cloudflare's `cert.pem`. When one changes, run `./update` from any bootstrapped machine.
- **The instance is the source of truth (2026-12-03):** Handy and agentd were rebuilt on the dev instance after the original beam work was lost. Beam drops its local dotfiles changes and pulls.

## One-time: beam catch-up (delete this section once done)

If this machine is beam and `~/.config/systemd/user/agentd.service` and `/etc/init.d/agentd` are both missing, agentd isn't set up here yet. Before other work, tell Yash and offer to:

1. Find the cloudflared tunnel the lost session left running (`rc-status`, `ps aux | grep cloudflared`, `~/.cloudflared/`). Note its name and hostname, then stop and remove that old service.
2. Install cloudflared if it's missing (`net-vpn/cloudflared`, with `sudo emerge --ask=n`).
3. Run `AGENTD_NAME=beam scripts/install.sh agentd`. It reuses the tunnel `handy-beam` if one exists. The OpenRC path is untested, so check `rc-service agentd status` and `/var/log/agentd.log`.
4. Check `curl -H "Authorization: Bearer $(cat ~/.config/agentd/token)" https://handy-beam.yashanand.dev/state`. Then have Yash add beam in the app.
5. Delete this section, commit and push.

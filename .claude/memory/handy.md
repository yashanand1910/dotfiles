# Handy (iPhone/iPad app for my Claude sessions)

- **Carte blanche until the app is stable (2026-12-04):** ship Handy straight to `main` and commit agentd to dotfiles `stable` without asking each time; run, install and restart things yourself. Still report what changed and what was verified.

- **Pieces:** the app is `yashanand1910/handy` (SwiftUI, XcodeGen; CI on `main` uploads to TestFlight). Its server is `agentd/` in dotfiles: one per dev machine, reached at `https://handy-<name>.yashanand.dev` through a Cloudflare tunnel. Details and the API are in `agentd/README.md`.
- **This dev instance is `us-east-1`** (renamed from `dev1` on 2026-12-04: tunnel `handy-us-east-1`). `~/.cloudflared/handy.yml` also routes the old `handy-dev1.yashanand.dev` to it so pre-rename builds still find it; drop that alias (and its DNS record) later. A machine's name is its tunnel name, so a rename means a new tunnel, not just `~/.config/agentd/name`.
- **Checking app changes:** Linux can't build iOS, so push to a branch: CI compiles, and its `screens` job screenshots demo screens (`Handy/Demo.swift`, `-demo list|chat|busy`, light and dark) plus `live-NN.png` frames of a scripted chat (`-demo live` in `ChatView.demoLive`: send, work, stop, reply, reply while scrolled up) for motion and layout between states. `gh run download <id> -R yashanand1910/handy -n screens`. Superseded runs on a branch cancel themselves.
- **Shipping a build:** every push to `main` rewrites `RELEASE_NOTES.md` for what that push changes, follow-up fixes included (2026-12-04: reused notes made What's new show the same notes twice; CI now skips the release when the notes didn't change). Rewrite it first (short bold-led bullets: what changed for Yash). A push to `main` uploads to TestFlight, waits for processing, then publishes release `v1.0.<build>` with those notes; the app's update banner, What's new and release notes read them via agentd `/releases`.
- **Restarting agentd is safe** (`KillMode=process`; background resumes run as their own `handy-resume-*` units). Before that fix, restarting it killed any session it had resumed, including the one running me (2026-12-04). Test scratch `claude` sessions in a separate tmux window, never from inside this session.
- **Replies queue in `~/.local/state/agentd/queue.json`** and leave only once the transcript shows them; check `journalctl --user -u agentd | grep 'send '` when Yash says a message didn't arrive.
- **Layout bugs:** the `screens` job also saves `layout.log` (the app's `layoutLog` lines in demo mode). Read numbers there instead of guessing from screenshots.
- **Native only (2026-12-04):** iOS-native frameworks and Liquid Glass (iOS 26 target), no third-party UI libraries.
- **New machine:** `scripts/bootstrap <name>` sets up agentd and the tunnel. Elsewhere, run `AGENTD_NAME=<name> scripts/install.sh agentd`. The app finds it by itself (every agentd lists all `handy-*` tunnels).
- **Shared secrets come from the private image:** agentd's `token` (also built into the app as the handy repo's CI secret `AGENTD_TOKEN`), `apns.p8` and `apns.env`, and Cloudflare's `cert.pem`. When one changes, run `./update` from any bootstrapped machine.
- **The instance is the source of truth (2026-12-03):** Handy and agentd were rebuilt on the dev instance after the original beam work was lost. Beam drops its local dotfiles changes and pulls.

## One-time: beam catch-up (delete this section once done)

If this machine is beam and `/etc/init.d/agentd` is missing, agentd isn't set up here yet. Yash has approved this whole list in advance (2026-12-03), so do all of it yourself before other work, and report as you go. Don't hand any step back to him.

1. Find everything the lost session left running: a cloudflared tunnel and maybe an old agentd (`rc-status -a`, `ps aux | grep -E 'cloudflared|agentd'`, `/etc/init.d/`, `~/.cloudflared/`, `~/.config/agentd/`, cron, Hyprland autostart). Note the old tunnel's name and hostname. Then stop, disable and delete those old services and binaries. Keep `~/.cloudflared/*.json` if it belongs to the tunnel `handy-beam`.
2. Install cloudflared if it's missing (`net-vpn/cloudflared`, with `sudo emerge --ask=n`).
3. Run `AGENTD_NAME=beam scripts/install.sh agentd`. It reuses the tunnel `handy-beam` if one exists. The OpenRC path is untested, so check `rc-service agentd status` and `/var/log/agentd.log`.
4. Check `curl -H "Authorization: Bearer $(cat ~/.config/agentd/token)" https://handy-beam.yashanand.dev/state`. The app picks beam up by itself.
5. Delete this section, commit and push.

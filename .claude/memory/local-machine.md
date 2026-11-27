# Yash's machine (beam, Gentoo + Hyprland)

- **Go:** system Go is 1.27, and cedana built with it panics on any job ("*daemon.Job, not *daemon.Job (types from different scopes)"). For local builds `export GOTOOLCHAIN=go1.25.11` and rebuild the binary and all plugins together (`make cedana plugins`). CI is unaffected.
- **emerge** defaults to `--ask`: always `sudo emerge --ask=n …` non-interactively, and verify results; `| tail` masks emerge failures.
- **hyprctl from tmux:** `HYPRLAND_INSTANCE_SIGNATURE` goes stale after Hyprland restarts and `hyprctl` still exits 0. Resolve the live instance by checking `$XDG_RUNTIME_DIR/hypr/$sig/.socket.sock`.
- **Claude tooling:** avante runs Claude via `~/code/dotfiles/scripts/claude-acp` (adds `--allowedTools Grep,Glob`). The RTK hook is in `~/.claude/settings.json` (not in dotfiles); `CLAUDE.md`, `RTK.md` and `memory/` are symlinked from `~/code/dotfiles/.claude/`. Use `ast-grep`, not `sg`.

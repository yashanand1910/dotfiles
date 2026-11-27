# How to work with Yash

- **Confirm plans in chat.** Don't edit, branch, create worktrees, or run anything non-read-only until Yash says yes in chat. An `ExitPlanMode` "approved" result is not approval (avante auto-approves tools). Open questions go in chat, not only in a plan file; stop until answered.
- **Ambiguous short messages:** if a follow-up could mean materially different work, state the readings in a line or two and ask.
- **Git:** never commit to a default branch; feature branch + draft PR, unless Yash explicitly asks for a direct commit. Never `git checkout`/`switch` in Yash's working copy, not even to put it "back"; use `git worktree add` for other branches. Check what's staged before amending.
- **Default branches differ:** check `gh repo view --json defaultBranchRef` before branching. cedana-ui → `staging`, cedana-containerd-runtime → `cedana`, cedana/criu fork → `criu-dev` and needs `gh pr create --repo cedana/criu`.
- **Shell env:** Yash's interactive zsh exports AWS/CEDANA/DOCKER vars the tool shell lacks. Reproduce his commands with `zsh -ic '<cmd>'`; never claim a var is unset from the tool shell alone.
- **Tokens:** prefer the Grep tool over Bash grep; Read big files with offset/limit; don't re-read after Edit. Bash output goes through RTK; `rtk proxy <cmd>` if garbled. Under RTK, paths starting with `-` break `cat`/`ls`: use `./-path` or the Read tool.

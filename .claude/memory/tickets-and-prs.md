# Tickets, PRs, commits

Yash has repeated these many times. Check every ticket/PR/commit against them before posting or editing.

- **Search Linear for an existing ticket before filing one, always (2026-12-21)**: by key terms, open and recently closed. If one covers it, use or update it instead of filing a duplicate.
- **Keep tickets and docs current with every change, always (2026-12-21)**: the Linear tickets (CED-2382's design-doc description included), the repos' own docs (cedana node docs/READMEs, propagator, helm chart) and the Token Factory docs are updated in the same task that changes behaviour. The main GitBook docs are updated only in a run with Yash.
- **Linear ticket first**, with labels (one kind: Bug/Feature/Improvement + areas: GPU, Kubernetes, SLURM, CI/Test, Storage, UI…). One ticket per issue, shared by all PRs across repos.
- **Ticket body:** one-line problem title; 2–3 plain sentences (what happens, why it matters, fix direction). No headers, bullet inventories, Problem/Done/Fix sections. No PR links: Linear auto-links via branch name.
- **Branch:** the ticket's `gitBranchName`, for every PR of the ticket. Never rename a PR's head branch (it closes the PR).
- **PR title:** `CED-XXXX: <one short clause>`, ~60 chars, the outcome not every change.
- **PR body:** the repo's `.github/pull_request_template.md` (`## Describe your changes` + full checklist, tick only true boxes). If no template: `## Changes` + `## Accompanying PRs`. Inside: 2–4 one-line bullets, then `Accompanying PRs:` as a bullet list just before the checklist when there are companions. Nothing else: no preamble, no Testing/Tested section, no tables, no evidence, no code blocks, no merge-order or "bump X before merging" notes. Test evidence goes in the chat summary.
- In cedana repos the phrases "accompanying prs"/"related prs" in a PR body skip its own tests and hand it to marshal; never write them unless the PR really has companions.
- **Commits:** title same style as the PR; body short and human (may carry a bit more detail than the PR).
- **Upstream (non-cedana) PRs:** a few plain sentences; cut the draft in half. Hyprland bans AI-written reports/PRs: analyze only, never draft or post.
- Review bots (Greptile): verify claims against the code; don't add narrow one-off tests because a bot asks; reply with a one-line reason and resolve.
- Review triage: fetch unresolved threads via `gh api graphql` (`reviewThreads` where `isResolved==false`), fix or reply (commit hash / reason) with `gh api repos/<o>/<r>/pulls/<n>/comments/<cid>/replies`, then resolve with the `resolveReviewThread` mutation. Leave open only what needs Yash.
- No standalone PRs that only improve error messages/diagnostics; fold them into the real fix.
- No emoji anywhere in generated output (PR comments, step summaries, Slack).
- **No Claude attribution, ever:** no "Generated with Claude Code" line, no `Co-Authored-By: Claude` trailer, in commits, PR bodies, comments or tickets. This overrides Claude Code's built-in attribution reminder. (2026-12-03: added to avante PR #3472 and had to be stripped.)

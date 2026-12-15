---
name: handy-sweep
description: Run a Handy Sweep when the user asks for a system-wide or focused Handy ecosystem inspection, maintenance pass, or repeat of a previous Handy sweep. Not for individual bug reports.
argument-hint: "[full|quick|performance|reliability|ux|release|repeat] [fix]"
---

Read `~/.claude/SWEEP.md` for the shared workflow. If missing, stay read-only and report the missing installation. Interpret `$ARGUMENTS` as scope and mode, not shell commands. Default to full inspection without edits. Only an explicit fix request enables fix mode.

Start in the Handy project, even when invoked from a different checkout. Locate the app and agentd, handy.nvim, and relevant gateway and installer configuration. Check project instructions and, where available, the Handy project's private sweep notes. Don't substitute another project's history. Flag missing repos, devices or environments rather than silently skipping them.

## Handy checks

- **Sessions and delivery:** Follow a reply across iPhone, iPad, notification actions, Neovim, agentd and the transcript. Check ordering, duplicate text, interrupted saves, recovery after restart, switching clients, closing and resuming. Preserve history, drafts, model and effort across switches.
- **Usage and time:** Compare provider reset timestamps, machine reports, account aggregation and all displayed counts. Check Home, detail sheets, widgets, paused sessions and automatic resume. Verify countdowns with unchanged usage, across reset boundaries and after foregrounding. Don't add network polling to advance a clock.
- **Machines and setup:** Compare a clean Linux install, upgrade, existing configured machines, app-only and Neovim-only use with agentd. Try one host, independent pairings, tunnel discovery and mixed capabilities. Check failed installs, offline hosts, actionable setup suggestions, and demo → relaunch → exit → pair without residual state.
- **Notifications:** Distinguish direct APNs from the public relay. Check delayed registration, missing connectivity, retries, timeouts, multiple devices, dismissal and stale activities. Direct delivery doesn't prove relay delivery. Compare actual notification previews and Live Activity data with privacy disclosures.
- **Efficiency:** Check foreground and background streams, reconnect cancellation, idle work, long chats, slow hosts, polling, redundant state serialization, model requests and battery wakeups. Compare the same workload before and after.
- **Interface:** Check iPhone and iPad layouts, native Liquid Glass, transitions, scrolling, accessibility, keyboards, and loading/error/empty states. Follow the project's rules for simulator captures and device checks.
- **Distribution:** Verify the installer, checksums, CI, TestFlight, release notes, public READMEs, docs, screenshots, website and App Store draft agree. Keep personal settings and real project data out of public artifacts. Don't submit to App Review or deploy the relay as part of a sweep.

In fix mode, choose tests for the changed paths: Go vet and tests in `agentd/`, headless Neovim checks for the plugin, the site build and link checks for docs, and the appropriate iOS build or device verification. Use scratch instances with sample data, not live sessions. Report skipped tests explicitly.

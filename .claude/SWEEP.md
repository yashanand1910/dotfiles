# Engineering sweep

Use the calling skill's project scope and regression cases. A sweep is not a request to rewrite the project.

## Pick the scope and mode

- Default: **full, inspect only**. Inspect read-only evidence; don't edit, run mutating checks, create branches, restart services or publish. A narrower request limits the scope, not the verification standard.
- **quick**: recent changes, user reports and prior regressions. **performance**, **reliability**, **ux** or **release**: follow that concern across all affected components.
- **repeat**: reuse the last scope and cases from this project's history or private memory, not the last permissions or conclusions. If unavailable, say so and use full inspection.
- **fix**: inspect first, then propose a short, prioritized plan with checks. Follow the user's approval rules before changing anything. Only fix confirmed problems in scope. Don't infer permission to publish, deploy or submit from this command.

## Work through the system

1. Identify the repositories, current branches, worktrees, local changes and relevant deployed versions. Read their instructions. Note what you cannot verify. Start with user-reported cases, then check the rest of the selected scope.
2. Trace each behavior from source through persistence, transport, caches and all consumers. Check both a fresh minimal install and an established setup. Include unavailable dependencies, slow networks, background/resume, restarts, upgrades and partial failure. Compare the same behavior across clients and devices.
3. Check correctness and recovery first. Compare documented access and privacy expectations for ordinary users and maintainers. Review data handling and retention statements without collecting private content. Never weaken permissions, copy credentials or change the user's working configuration for a test.
4. Look for avoidable CPU, memory, I/O, network, battery and inference costs. Measure representative workloads before claiming savings. Check UI behavior, accessibility, consistency, maintainability, onboarding and release materials. Prefer deleting unnecessary work over adding abstractions.
5. For every finding, identify sibling instances and the smallest common fix. Reproduce the original case when authorized. Separate observations from hypotheses; a code reading is not a runtime reproduction. Rank by impact: P0 data loss or outage, P1 broken behavior, P2 efficiency or consistency, P3 worthwhile polish.
6. In fix mode after approval, isolate changes from other work, add regression coverage, then rerun the original case and sibling scenarios. Compare with baseline. Respect each repo's shipping rules. Don't call something fixed if the reported case wasn't rechecked.

## Hand back

Lead with the decision and highest-impact findings. Give symptoms, affected users, evidence (`path:line` or test), and the next action. Separate verified fixes, unverified changes, open findings and blocked checks. State which components were actually covered. No invented scores or padding.

Keep procedure here, stable project checks in the skill, and private context in project memory. When authorized to save a handoff, keep only the last scope, durable user-reported regression cases and pointers to outstanding work. Recheck stale items and retire resolved ones. Don't copy logs, credentials, or a running issue tracker into the skill.

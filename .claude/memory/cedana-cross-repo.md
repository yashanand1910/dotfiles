# Cedana facts that span repos

- **Marshal** groups PRs by Linear ticket (branch `ced-N`) into one integration run; a cedana-gpu PR in the group makes GPU tests use that PR's alpha build.
- **Submodules under review** (e.g. cedana `plugins/runc`, `plugins/crun`): the parent repo checks out the submodule's feature branch, so the gitlink points at the PR head.
- **Propagator `alpha` channel is a superset of release.** Tests with `build=alpha` need the run's binaries published first; keep pre-test propagator uploads in release.yml.
- **SDK:** never open a manual cedana-propagator-sdk PR; the propagator's `sdk.yml` regenerates it. Go consumers pin the SDK branch of the same name as the propagator PR branch, then bump to SDK main after merge.
- **Releasing a cedana GitHub action** (cedana-test-summary, cedana-publish-summary…): tag `vX.Y.Z` + move `vX`, `gh release create vX.Y.Z --generate-notes`, and have Yash tick "Publish to Marketplace" on the release page.
- **Releasing marshal:** direct commits to `main` (a push deploys it on Northflank), tag `vX.Y.Z`, then `gh release create` with short bullet notes plus a compare link; marshal's changelog reads the GitHub releases, so a tag alone shows nothing.
- **SigNoz:** tenant UI `https://wzbl-jiit.us.signoz.cloud`. The MCP key can't create saved views; build explorer links from the template in cedana `test/helpers/metrics.bash` (~line 23). Laptop daemon logs: `host.name = 'beam' AND cedana.service.url = 'https://yash.cedana.ai/v1'`.
- **Northflank:** the API rate limit is per team and shared with production marshal. Check deploys with `curl https://marshal.cedana.ai/healthz`; poll `nf` at most every 60s and stop superseded watches.

# Cedana facts that span repos

- **Marshal** groups PRs by Linear ticket (branch `ced-N`) into one integration run; a cedana-gpu PR in the group makes GPU tests use that PR's alpha build.
- **Submodules under review** (e.g. cedana `plugins/runc`, `plugins/crun`): the parent repo checks out the submodule's feature branch, so the gitlink points at the PR head.
- **Propagator `alpha` channel is a superset of release.** Tests with `build=alpha` need the run's binaries published first; keep pre-test propagator uploads in release.yml.
- **SDK:** never open a manual cedana-propagator-sdk PR; the propagator's `sdk.yml` regenerates it. Go consumers pin the SDK branch of the same name as the propagator PR branch, then bump to SDK main after merge.
- **Releasing a cedana GitHub action** (cedana-test-summary, cedana-publish-summary…): tag `vX.Y.Z` + move `vX`, `gh release create vX.Y.Z --generate-notes`, and have Yash tick "Publish to Marketplace" on the release page.
- **Releasing marshal:** direct commits to `main` (a push deploys it on Northflank), tag `vX.Y.Z`, then `gh release create` with short bullet notes plus a compare link; marshal's changelog reads the GitHub releases, so a tag alone shows nothing.
- **SigNoz:** tenant UI `https://wzbl-jiit.us.signoz.cloud`. The MCP key can't create saved views; build explorer links from the template in cedana `test/helpers/metrics.bash` (~line 23). Laptop daemon logs: `host.name = 'beam' AND cedana.service.url = 'https://yash.cedana.ai/v1'`.
- **RunsOn (CI runners):** the `runs-on-tf` stack is Terraform in `cedana/.github-private` `terraform/runs-on/` (state in S3, account 099159335177; run terraform via `zsh -ic`), and the org-wide runner/pool config is that repo's `.github/runs-on.yml`. Upgrade = bump the module `version`, plan, apply. A job log's "Runner details" table shows the live version. (v3.7.1 since 2026-12-10, CED-2715.) GPU runner images (CUDA 12.8, 13.2, 13.5, newest last in cedana's `test_gpu.yml` matrix) are AWS Ubuntu 24.04 Deep Learning Base AMIs built by that repo's `images/cuda/build.sh`, which masks `dlami-nvme.service` (it races RunsOn's RAID0 on the local NVMe; on v3.7.1 the agent then shuts the instance down) and checks each image on a GPU. A GPU job stuck queued: read the instance's `runs-on-tf/ec2/instances` log stream for "Failed to boot agent".
- **Northflank:** the API rate limit is per team and shared with production marshal. Check deploys with `curl https://marshal.cedana.ai/healthz`; poll `nf` at most every 60s and stop superseded watches.

## Rules for the cedana repo (2026-12-23)

`cedana/cedana` is the main repo, which I designed. Hold my work, Claude's and every PR reviewed there to these, 100%:

- **Separation of concerns.** Everything GPU lives in `internal/cedana/gpu`; everything of a plugin lives in that plugin (`plugins/<name>`). Base code (`internal/cedana/{filesystem,streamer,criu,process,job,...}`, `pkg/`) never imports the gpu package or a plugin, and has no logic, file format or special case for one. Only the places that compose a request's adapters (`internal/cedana/{dump,restore,run,manage,...}.go`, `server.go`) may import gpu, and only to add its adapters.
- **When a base step needs something from a plugin**, add a neutral hook or field that any plugin could fill, and let the plugin fill it from its own package.
- **Config before commands.** No subcommand for what a config setting can do; a new command needs a real, shown use (not only tests and docs).
- **Comments** only where the code can't say it itself.
- The repo's own `AGENTS.md` has the full version, with a test that checks the imports.

(Said after PR #1011 made `filesystem` import `gpu` and added `checkpoint keygen`/`verify`.)

**Entitlements are uniform:** never treat GPU specially among an organization's capabilities (gpu, kubernetes, slurm, storage, token-factory), in UI, messages, docs or code.

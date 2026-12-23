# dotfiles

My dev environment: zsh (oh-my-zsh), tmux and Neovim (lazy.nvim, Mason, Treesitter, and
handy.nvim for Claude Code sessions), plus Go, Rust, Node, Python, Docker and Kubernetes
tooling. It ships as a Docker image and installs the same way on Ubuntu hosts. The repo
also holds my desktop setup (Gentoo, Hyprland, kitty and friends).

Feel free to use it. Everything except the private image works without my keys.

## Layout

| Path | What |
| --- | --- |
| `.zshrc`, `.oh-my-zsh/` | Shell config, custom theme and completions (linked into `~/.oh-my-zsh/custom`) |
| `.tmux.conf` | tmux config (plugins via tpm) |
| `.config/nvim/` | Neovim config, see `init.lua` |
| `.config/{hypr,kitty,mako,tofi,btop,qutebrowser}/` | Desktop configs |
| `.config/btop/btop.conf.default` | btop's settings, copied over `btop.conf` on each update (edit this one) |
| `.config/presenterm/` | Slides config for `scripts/deck` |
| `.gitconfig`, `.gitignore`, `.vimrc` | Misc dotfiles |
| `.claude/` | Global Claude Code instructions (linked into `~/.claude`) |
| `scripts/install.sh` | Installs the environment, one step at a time; used by both the image and hosts |
| `scripts/bootstrap`, `scripts/nuke` | Set up / tear down an Ubuntu host |
| `gateway/` | The model gateway's config (see Model gateway) |
| `scripts/` (rest) | Small desktop helpers (tmux, Hyprland, boot, browser) |
| `Dockerfile`, `private.Dockerfile`, `entrypoint` | Dev images |
| `update` | Bring this machine up to date: commit and push `.claude/memory`, pull, then apply (Ubuntu: every install step; elsewhere the user steps, listing missing tools) |
| `push` | Commit and push this checkout's config (asks before committing) |
| `publish` | `push`, `update`, then build and push both images |
| `gentoo/`, `etc/` | Kernel config, `make.conf`, OpenRC hooks |
| `archive/` | Configs I no longer use (i3, alacritty, wezterm, ...) |

## What gets installed

`scripts/install.sh <step>...` is the single source of truth. Versions are pinned at the
top of the script, and anything without a pin installs the latest release.

| Step | Installs |
| --- | --- |
| `packages` | Build tools, git, zsh, tmux, Python, gdb, cmake, jq, ... and the `en_US.UTF-8` locale |
| `docker-cli` / `docker-engine` | Docker CLI with buildx and compose (the image uses the host's socket) / the full engine |
| `nvidia` | NVIDIA container toolkit |
| `nvim` | Neovim release tarball |
| `node` | Node.js LTS (Mason servers, copilot.vim), Northflank CLI (`nf`, logged in by `NORTHFLANK_API_TOKEN` in `env.zsh`) |
| `go` | Go |
| `tools` | ripgrep, fd, btop, lazydocker, tree-sitter CLI |
| `gh` | GitHub CLI |
| `k8s` | kubectl, k9s, helm |
| `aws` | AWS CLI v2 |
| `cloudflared` | Cloudflare tunnel client |
| `zsh` | oh-my-zsh, zsh-autosuggestions, zsh-syntax-highlighting, zsh-claude-code, fzf |
| `tmux` | tpm |
| `rust` | rustup (stable) |
| `claude` | Claude Code |
| `cargo-tools` | rtk (with its Claude Code hook), ast-grep and presenterm |
| `aws-toolkit` | uv, and the AWS Agent Toolkit for Claude Code: AWS skills, their update hook and the AWS MCP server (signs as whichever AWS credentials the session has: `env.zsh`'s cedana keys) |
| `link` | Symlinks this repo into `$HOME` (anything already there is moved to `*.bak`) |
| `nvim-plugins` | Installs and builds nvim's plugins (and updates them on reruns), so the first nvim doesn't have to |
| `claude-history` | Syncs Claude Code project memory, transcripts and prompt history with every machine (see Claude history) |
| `gateway` | Runs the model gateway as a service and points Claude Code at it (see Model gateway) |
| `agentd` | Installs agentd the way any user does (the [handy](https://github.com/yashanand1910/handy) installer and `agentd setup`) with this setup's settings, plus its Cloudflare tunnel as a service |

The steps up to `cloudflared` run as root and the rest as your user.

## Docker

The public image is `yashanand1910/dev` (CUDA devel on Ubuntu 26.04).

```bash
docker run -it --name dev \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v ~/.ssh:/home/yashanand/.ssh \
    --gpus all \
    yashanand1910/dev
```

- **Docker socket** (optional): the entrypoint adds the user to a `docker` group that
  matches the socket's GID, so `docker` works inside the container.
- **`~/.ssh`** (optional): reuses your SSH keys.
- **`--gpus all`**: needs the NVIDIA container toolkit on the host. Drop it if you have no GPU.

To use your GPG keys, export them and mount them in. The entrypoint imports them and
trusts them ultimately.

```bash
gpg --export <KEY_ID> > ~/.gnupg/public.key
gpg --export-secret-keys <KEY_ID> > ~/.gnupg/private.key
docker run -it --name dev \
    -v ~/.gnupg/public.key:/home/yashanand/host-public.key \
    -v ~/.gnupg/private.key:/home/yashanand/host-private.key \
    yashanand1910/dev
```

To build the image for your own user:

```bash
docker build --build-arg USER=$(whoami) -t dev .
```

### Private image

`yashanand1910/dev-private` is the public image plus my keys and logins: SSH, GPG,
`env.zsh`, `gh` and Docker Hub. It also replaces the copied dotfiles with a real git
checkout. `update` builds it with `$HOME` as the context, so these need to exist:

- `~/.ssh/`
- `~/.gnupg/public.key` and `~/.gnupg/private.key`
- `~/.oh-my-zsh/custom/env.zsh`
- `~/.config/agentd/token`, `~/.config/handy-relay/` (the push relay's `apns.p8` and
  `apns.env`, for the handy repo's `ci/relay-lambda.sh`; agentd itself pushes through the
  relay like anyone's) and `~/.cloudflared/cert.pem`, whichever exist
- `GITHUB_KEY` and `DOCKERHUB_KEY` in the environment (passed as build secrets, so they
  don't show up in `docker history`)

## Ubuntu host

`scripts/bootstrap` runs the same install steps as the image, copies my keys and logins out
of the private image, then syncs Claude Code history (see Claude history below):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/yashanand1910/dotfiles/stable/scripts/bootstrap) <name>
```

- `<name>` is what the machine is called in Handy, and its agentd URL is
  `https://handy-<name>.yashanand.dev`. It defaults to the hostname.

- Run it as your own user; it uses sudo where it needs to.
- If Docker isn't logged in, it asks for the Docker Hub password.
- Log out and back in afterwards to pick up zsh and the `docker` group.
- It never touches the host's `~/.ssh/authorized_keys`.
- If Docker or the NVIDIA toolkit were already installed, it leaves them alone (and so
  does `nuke`).

Without access to the private image, run the steps yourself instead:

```bash
git clone https://github.com/yashanand1910/dotfiles ~/code/dotfiles
cd ~/code/dotfiles
sudo scripts/install.sh packages docker-engine nvim node go tools gh k8s
scripts/install.sh zsh tmux rust claude link
```

`scripts/nuke` removes everything `bootstrap` set up:

- keys and logins (but not `authorized_keys`), and shell history
- dotfile symlinks (restoring any `*.bak` files)
- the toolchains, the third-party apt packages and their repos
- the dev images
- the repo itself

It warns first if the repo has unpushed changes, then asks you to type `nuke` (or pass
`--yes`). Generic apt packages such as git, curl and zsh stay.

## Other machines

Only the symlinks, for any OS:

```bash
git clone https://github.com/yashanand1910/dotfiles ~/code/dotfiles
DOTFILES=~/code/dotfiles ~/code/dotfiles/scripts/install.sh link
```

This expects oh-my-zsh to be installed already (`install.sh zsh` does that). For plain
Vim, `.vimrc` uses vim-plug:

```bash
curl -fLo ~/.vim/autoload/plug.vim --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
```

then run `:PlugInstall`.

## First run

- **Neovim**: lazy.nvim installs the plugins on first launch, and some build with
  `make`/cargo. Treesitter compiles its parsers and Mason installs the language servers
  in the background. Check progress with `:Lazy` and `:Mason`.
- **tmux**: press `prefix + I` to install the plugins.
- **Claude Code**: run `claude` once to log in. agentd runs the sessions (hosted, see the handy repo's
  `agentd/README.md`) and [handy.nvim](https://github.com/yashanand1910/handy.nvim) (`<leader>a`) shows them in
  nvim.

## Publishing

`./publish` pushes the repo (`./push`), brings the machine up to date (`./update`),
then builds and pushes `yashanand1910/dev`, and `dev-private` on top of it. Any machine can
run it (an Ubuntu host, or beam on Gentoo) and the images come out the same: `dev` is built
from the commit, not the working tree, and it stops before building if a secret
`dev-private` needs is missing. Uncommitted changes may be another session's: in a terminal
it asks before committing them, otherwise it stops.

## Model gateway

Every Claude Code session reaches its model through a local LiteLLM proxy,
`scripts/gateway` on `127.0.0.1:7788` (the `gateway` step runs it as a service and sets
`ANTHROPIC_BASE_URL` in `~/.claude/settings.json`). Claude models go to Anthropic unchanged,
with the session's own login. Every other lab's models go through OpenRouter as
`openrouter/<lab>/<model>` (its key is `OPENROUTER_API_KEY` in `env.zsh`, paid from its credit).

- Its key is `~/.config/gateway/key`; Claude Code sends it in `x-litellm-api-key`.
- LiteLLM runs from a venv in `~/.local/share/gateway`, pinned by `GATEWAY_LITELLM` in
  `scripts/install.sh`.
- The step restarts the gateway only when LiteLLM, its config or Claude Code's version
  changed, since a restart interrupts requests in flight. If it doesn't come up, the step
  takes the setting out again, so Claude Code talks to Anthropic directly.
- Sessions on non-Claude models get auto mode's permission checks from the gateway
  (`handy-reviewer`: GPT-6.2 Sol, then Gemini Flash on OpenRouter when ChatGPT's limit is hit),
  so they don't need Anthropic's quota. Claude sessions keep Anthropic's own checks. A session
  that stops getting those checks (after a Claude 429, say) makes its own classifier requests,
  which go to `handy-classifier` (`CLAUDE_CODE_AUTO_MODE_MODEL`): Sonnet, then Gemini Flash
  when Claude's limit is hit, so auto mode keeps working (each check then takes 20–40 s).
  With no verdict, an action that needs one is blocked or asks.
- Logs: `journalctl --user -u gateway` (beam: `/var/log/gateway.log`).

## Presentations

`deck <slides.md> [dir]` presents a markdown deck ([presenterm](https://github.com/mfontanini/presenterm)
syntax) full screen in its own tmux session, from kitty or Rootshell alike. `prefix + S`
shows or hides my own zsh beside the slide, and my usual splits (`prefix + %` or `"`) add
more. Every shell starts in `[dir]` (default: the deck's folder) with the deck's
shell file already loaded (`<slides>.zsh` beside the slides, else `deck.zsh`; `.zshrc` does it, nothing is
typed); the `S` shell keeps its state while hidden. Keep the file quick to source: start anything slow in the background. `prefix + O` opens a link shown on the slide in the browser of the device driving
the terminal (`scripts/open-url`), with a menu when there are several. Images
(`![](pic.png)`, `![image:width:50%](pic.png)`) go through tmux by kitty's protocol, compressed by
a patch `install.sh cargo-tools` builds presenterm with; keep them near the size shown. In the slides: space and arrows move, `Ctrl-e` runs a `+exec` snippet, `Ctrl-p`
lists the slides, `q` ends the deck and returns to the previous session.

## Project sweeps

`/handy-sweep` inspects the Handy ecosystem without making changes. Use `/handy-sweep quick`
for recent regressions, `/handy-sweep reliability fix` to inspect and plan fixes, or
`/handy-sweep repeat` for the previous scope (read-only unless you add `fix`).

- [SWEEP.md](.claude/SWEEP.md) is the common process, read on demand.
- For another project, add `.claude/skills/<project>-sweep/SKILL.md` following the
  [Handy example](.claude/skills/handy-sweep/SKILL.md). Keep only public-safe checks here.
  `scripts/install.sh link` links each skill separately; other machines pick them up on `./update`.
- Keep private cases and handoffs in the project's Claude memory, synced separately as below.

## Claude history

Global memory and instructions (`.claude/`) are in this repo (`./update` commits and pushes
memory edits, and a file edited on two machines keeps both sides). Each project's memory, the
session transcripts and the prompt history (`~/.claude/projects`, `~/.claude/history.jsonl`)
sync through the private repo `yashanand1910/claude-history` instead: `scripts/claude-history`
(the `claude-history` step) commits this machine's, merges every other machine's and pushes.
`./update`, bootstrap and spawns from Handy run it, so a machine is caught up with everything
the others had at their last update. Nothing syncs in the background.

- Merges never drop anything: transcripts and the prompt history only grow, so both sides'
  lines are kept, and so are both sides of a memory file edited on two machines. Deletions
  sync.
- Project folders are named after paths, and the home differs (`/home/yashanand` in the
  image, `/home/ubuntu` on EC2, beam's own). Every `/home/<user>/...` project folds into the
  `/home/yashanand/...` one, which is what's synced; this machine's names link to it.
- Files over 95 MB stay local (GitHub refuses 100 MB); the sync lists them.
- Its git repo is `~/.local/share/claude-history`, with `~/.claude` as the work tree.

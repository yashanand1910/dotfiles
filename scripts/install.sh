#!/bin/bash
# Installs the dev environment one step at a time. Shared by the Dockerfile and
# scripts/bootstrap so the image and Ubuntu hosts stay in sync.
#
# Usage: install.sh <step>...
#   root steps: packages docker-cli docker-engine nvidia nvim node go tools gh k8s aws
#   user steps: zsh tmux rust claude cargo-tools aws-toolkit link nvim-plugins claude-history gateway

set -euo pipefail

GO_VERSION=${GO_VERSION:-1.27.3}
NVIM_VERSION=${NVIM_VERSION:-0.12.6}
K9S_VERSION=${K9S_VERSION:-0.51.0}
TREE_SITTER_VERSION=${TREE_SITTER_VERSION:-0.27.1}
NODE_MAJOR=${NODE_MAJOR:-24}
DOTFILES=${DOTFILES:-$HOME/code/dotfiles}

export DEBIAN_FRONTEND=noninteractive

# arch <x86_64 name> <aarch64 name>
arch() {
    case $(uname -m) in
    x86_64) echo "$1" ;;
    aarch64) echo "$2" ;;
    *)
        echo "Unsupported architecture: $(uname -m)" >&2
        exit 1
        ;;
    esac
}

clone() {
    [ -d "$2" ] || git clone --depth 1 "$1" "$2"
}

# Symlink $1 to $2, moving aside anything real that is already there
link() {
    mkdir -p "$(dirname "$2")"
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        mv "$2" "$2.bak"
    fi
    ln -sfn "$1" "$2"
}

step_packages() {
    apt-get update
    apt-get install -y build-essential git zsh wget curl sudo tmux \
        python3-pip python3-venv gpg net-tools lsof locales man-db \
        zip unzip tar gzip gdb jq cmake bc ca-certificates
    locale-gen en_US.UTF-8
}

docker_repo() {
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$UBUNTU_CODENAME") stable" \
        >/etc/apt/sources.list.d/docker.list
    apt-get update
}

# CLI only, for docker-in-docker via the host socket
step_docker-cli() {
    docker_repo
    apt-get install -y docker-ce-cli docker-buildx-plugin docker-compose-plugin
}

step_docker-engine() {
    docker_repo
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

step_nvidia() {
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey |
        gpg --batch --yes --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
    curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list |
        sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
            >/etc/apt/sources.list.d/nvidia-container-toolkit.list
    apt-get update
    apt-get install -y nvidia-container-toolkit
    nvidia-ctk runtime configure --runtime=docker
}

step_nvim() {
    local a
    a=$(arch x86_64 arm64)
    rm -rf /opt/nvim-linux-*
    curl -fsSL "https://github.com/neovim/neovim/releases/download/v${NVIM_VERSION}/nvim-linux-${a}.tar.gz" |
        tar -C /opt -xz
    ln -sf "/opt/nvim-linux-${a}/bin/nvim" /usr/local/bin/nvim
}

# Needed by mason (npm-based language servers) and copilot.vim. Also the Northflank CLI
# (nf), which logs in from NORTHFLANK_API_TOKEN in env.zsh
step_node() {
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash
    apt-get install -y nodejs
    npm install -g @northflank/cli
}

# Go is never missing while this runs: the new one is unpacked beside the old and swapped in
# (removing it first broke a `go build` running at that moment), and nothing happens when the
# version is already there.
step_go() {
    if [ "$(head -1 /usr/local/go/VERSION 2>/dev/null)" = "go$GO_VERSION" ] && [ -x /usr/local/bin/go ]; then
        return
    fi
    local tmp
    tmp=$(mktemp -d /usr/local/go.XXXXXX)
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-$(arch amd64 arm64).tar.gz" | tar -C "$tmp" -xz
    rm -rf /usr/local/go.old
    [ ! -e /usr/local/go ] || mv /usr/local/go /usr/local/go.old
    mv "$tmp/go" /usr/local/go
    rm -rf /usr/local/go.old "$tmp"
    ln -sf /usr/local/go/bin/go /usr/local/bin/go
}

step_tools() {
    apt-get install -y ripgrep fd-find btop
    ln -sf /usr/bin/fdfind /usr/local/bin/fd
    curl -fsSL https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh |
        DIR=/usr/local/bin bash
    # nvim-treesitter (main) compiles parsers with the tree-sitter CLI
    curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/v${TREE_SITTER_VERSION}/tree-sitter-linux-$(arch x64 arm64).gz" |
        gunzip >/usr/local/bin/tree-sitter
    chmod 755 /usr/local/bin/tree-sitter
}

step_gh() {
    mkdir -p -m 755 /etc/apt/keyrings
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
    chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        >/etc/apt/sources.list.d/github-cli.list
    apt-get update
    apt-get install -y gh
}

step_k8s() {
    local a tmp
    a=$(arch amd64 arm64)
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/kubectl" "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/${a}/kubectl"
    install "$tmp/kubectl" /usr/local/bin
    curl -fsSL -o "$tmp/k9s.deb" "https://github.com/derailed/k9s/releases/download/v${K9S_VERSION}/k9s_linux_${a}.deb"
    apt-get install -y "$tmp/k9s.deb"
    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4 | bash
    rm -rf "$tmp"
}

# AWS CLI v2 (updates it in place on reruns)
step_aws() {
    local tmp
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/aws.zip" "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip"
    unzip -q "$tmp/aws.zip" -d "$tmp"
    "$tmp/aws/install" --update
    rm -rf "$tmp"
}

# Publishes agentd at handy-<name>.yashanand.dev (see the handy repo's agentd/README.md)
step_cloudflared() {
    local tmp
    tmp=$(mktemp -d)
    curl -fsSL -o "$tmp/cloudflared.deb" \
        "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$(arch amd64 arm64).deb"
    apt-get install -y "$tmp/cloudflared.deb"
    rm -rf "$tmp"
}

step_zsh() {
    [ -d ~/.oh-my-zsh ] ||
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --skip-chsh --unattended --keep-zshrc
    local custom=~/.oh-my-zsh/custom
    clone https://github.com/zsh-users/zsh-autosuggestions $custom/plugins/zsh-autosuggestions
    clone https://github.com/zsh-users/zsh-syntax-highlighting $custom/plugins/zsh-syntax-highlighting
    clone https://github.com/matheus-poli/zsh-claude-code $custom/plugins/zsh-claude-code
    clone https://github.com/junegunn/fzf.git ~/.fzf
    ~/.fzf/install --key-bindings --completion --no-update-rc
    grep -qs '.local/bin' $custom/env.zsh || echo "export PATH=\$PATH:\$HOME/.local/bin" >>$custom/env.zsh
}

step_tmux() {
    clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
}

# Also needed by pipeline.nvim's build (cargo)
# Updates rustup's toolchain where it has one; leaves a system Rust (beam: Portage's) alone
step_rust() {
    if [ -x ~/.cargo/bin/rustup ]; then
        ~/.cargo/bin/rustup update
    elif command -v cargo >/dev/null; then
        echo "Rust comes from the system here"
    else
        curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path
    fi
}

# presenterm, patched to compress the images it sends by kitty's protocol: raw, a slide's picture
# takes seconds over ssh. Built again only when the version or the patch changes.
presenterm_zlib() {
    local version=0.16.1 patch=$DOTFILES/scripts/presenterm-zlib.patch src
    local mark=~/.local/state/presenterm-zlib want
    want="$version $(sha256sum <"$patch")"
    [ -x ~/.cargo/bin/presenterm ] && [ "$(cat "$mark" 2>/dev/null)" = "$want" ] && return
    src=$(mktemp -d)
    curl -fsSL "https://static.crates.io/crates/presenterm/presenterm-$version.crate" | tar -xz -C "$src"
    patch -d "$src/presenterm-$version" -p1 <"$patch"
    "$cargo" install --locked --force --path "$src/presenterm-$version"
    rm -rf "$src"
    mkdir -p "${mark%/*}"
    echo "$want" >"$mark"
}

# rtk (condenses command output for Claude, through a Bash hook), ast-grep and presenterm
# (slides for scripts/deck). cargo skips what's already installed, so an update costs
# nothing (add --force to upgrade them).
step_cargo-tools() {
    local cargo=~/.cargo/bin/cargo
    [ -x "$cargo" ] || cargo=cargo # beam: Portage's Rust
    "$cargo" install --locked ast-grep
    presenterm_zlib
    "$cargo" install --locked --git https://github.com/rtk-ai/rtk rtk
    # The hook alone: RTK.md is linked from the dotfiles (step link). Then it runs through
    # scripts/rtk-hook, which leaves auto-mode sessions alone (see there); rtk init adds its
    # own hook back whenever it's missing, hence the dedupe.
    (cd /tmp && PATH=$HOME/.cargo/bin:$PATH rtk init -g --hook-only --auto-patch)
    local settings=~/.claude/settings.json tmp
    tmp=$(mktemp)
    jq --arg hook "$DOTFILES/scripts/rtk-hook" '.hooks.PreToolUse |= (map(
        .hooks |= map(if .command == "rtk hook claude" then .command = $hook else . end)) |
        reduce .[] as $h ([]; if index([$h]) then . else . + [$h] end))' \
        "$settings" >"$tmp"
    mv "$tmp" "$settings"
}

# The installer also updates its own install; a claude installed some other way updates itself.
# Then adds the allow rules every machine's sessions need to ~/.claude/settings.json (kept
# beside any others there): auto mode refuses pushing, tagging and releasing even when asked to.
# The rtk forms are what its Bash hook rewrites those commands to.
step_claude() {
    if command -v claude >/dev/null && [ ! -x ~/.local/bin/claude ]; then
        claude update
    else
        curl -fsSL https://claude.ai/install.sh | bash
    fi
    local settings=~/.claude/settings.json tmp
    mkdir -p ~/.claude
    [ -s "$settings" ] || echo '{}' >"$settings"
    tmp=$(mktemp)
    jq '.permissions.allow = ((.permissions.allow // []) + [
        "Bash(git push:*)", "Bash(rtk git push:*)", "Bash(git tag:*)",
        "Bash(gh release create:*)", "Bash(rtk gh release create:*)"] | unique)' "$settings" >"$tmp"
    mv "$tmp" "$settings"
}

# The AWS Agent Toolkit for Claude Code: AWS skills in ~/.claude/skills, a startup hook that
# updates them, and the AWS MCP server, which runs through uvx (hence uv). Neither needs
# credentials; the MCP server signs with whatever the session has (env.zsh: the cedana account).
step_aws-toolkit() {
    if [ -x ~/.local/bin/uv ]; then
        ~/.local/bin/uv self update
    elif ! command -v uv >/dev/null; then
        curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
    fi
    if command -v aws >/dev/null; then
        aws configure agent-toolkit --yes
    else
        echo "No aws CLI here: skipping the AWS Agent Toolkit"
    fi
}

step_link() {
    local f
    for f in "$DOTFILES"/.config/*; do
        link "$f" ~/.config/"$(basename "$f")"
    done
    # btop rewrites its config on quit (each version its own way), so what's tracked is a copy
    cp "$DOTFILES/.config/btop/btop.conf.default" "$DOTFILES/.config/btop/btop.conf"
    for f in .gitconfig .gitignore .vimrc .zshrc .tmux.conf; do
        link "$DOTFILES/$f" ~/"$f"
    done
    link "$DOTFILES/scripts" ~/code/scripts
    for f in "$DOTFILES"/.oh-my-zsh/*; do
        link "$f" ~/.oh-my-zsh/custom/"$(basename "$f")"
    done
    for f in "$DOTFILES"/.claude/*.md; do
        link "$f" ~/.claude/"$(basename "$f")"
    done
    # Link individual skills, not the directory: machines can have their own too.
    for f in "$DOTFILES"/.claude/skills/*; do
        [ -f "$f/SKILL.md" ] || continue
        link "$f" ~/.claude/skills/"$(basename "$f")"
    done
}

# nvim's plugins (lazy.nvim), installed and built now rather than on the first nvim, which
# Handy starts for a new chat and gives up on while plugins install. Updates them on reruns.
step_nvim-plugins() {
    PATH=$HOME/.cargo/bin:$HOME/.local/bin:$PATH nvim --headless "+Lazy! sync" +qa
}

# Claude Code's project memory, transcripts and prompt history, synced with every machine
# through the private repo yashanand1910/claude-history (needs the GitHub SSH key)
step_claude-history() {
    "$DOTFILES/scripts/claude-history"
}

# openrc_service <name> <command> <args>: a supervised service running as this user (beam)
openrc_service() {
    sudo tee /etc/init.d/"$1" >/dev/null <<EOF
#!/sbin/openrc-run
# Written by dotfiles scripts/install.sh agentd
description="$1 for the Handy app"
supervisor=supervise-daemon
command="$2"
command_args="$3"
command_user="$USER"
respawn_delay=3
output_log=/var/log/$1.log
error_log=/var/log/$1.log
export HOME="$HOME"
depend() { need net; }
EOF
    sudo chmod 755 /etc/init.d/"$1"
    # The service runs as this user, which can't create its log in /var/log
    sudo touch /var/log/"$1".log
    sudo chown "$USER" /var/log/"$1".log
    sudo rc-update add "$1" default
    sudo rc-service "$1" restart
}

# The model gateway (scripts/gateway): LiteLLM on 127.0.0.1:7788, through which every Claude
# Code session here reaches its model. Restarts it only when what it runs changed (a restart
# interrupts every session's request in flight), and points Claude Code at it only once it
# answers.
GATEWAY_LITELLM=${GATEWAY_LITELLM:-1.113.4}
step_gateway() {
    local venv=~/.local/share/gateway conf=~/.config/gateway run settings=~/.claude/settings.json tmp i
    mkdir -p "$conf" ~/.claude
    chmod 700 "$conf"
    [ -s "$conf/key" ] || (umask 077 && echo "sk-$(openssl rand -hex 24)" >"$conf/key")
    [ -x "$venv/bin/python" ] || python3 -m venv "$venv"
    "$venv/bin/pip" install -q "litellm[proxy]==$GATEWAY_LITELLM"

    run=$({ echo "$GATEWAY_LITELLM"; PATH=$HOME/.local/bin:$PATH claude --version; cat "$DOTFILES/gateway/config.yaml" "$DOTFILES/scripts/gateway"; grep -s _API_KEY ~/.oh-my-zsh/custom/env.zsh; cat ~/.config/agentd/token 2>/dev/null; } | sha256sum)
    if [ -d /run/systemd/system ]; then
        mkdir -p ~/.config/systemd/user
        cat >~/.config/systemd/user/gateway.service <<EOF
[Unit]
Description=Model gateway for Claude Code (LiteLLM on 127.0.0.1:7788)
After=network-online.target

[Service]
ExecStart=$DOTFILES/scripts/gateway
Restart=always
RestartSec=2

[Install]
WantedBy=default.target
EOF
        sudo loginctl enable-linger "$USER"
        systemctl --user daemon-reload
        systemctl --user enable gateway
        if [ "$run" != "$(cat "$conf/running" 2>/dev/null)" ] || ! systemctl --user is-active -q gateway; then
            systemctl --user restart gateway
        fi
    elif command -v openrc-run >/dev/null; then
        if [ "$run" != "$(cat "$conf/running" 2>/dev/null)" ] || ! rc-service gateway status >/dev/null 2>&1; then
            openrc_service gateway "$DOTFILES/scripts/gateway" ""
        fi
    else
        echo "No systemd or OpenRC: start $DOTFILES/scripts/gateway yourself" >&2
        return 1
    fi
    echo "$run" >"$conf/running"

    [ -s "$settings" ] || echo '{}' >"$settings"
    tmp=$(mktemp)
    for i in $(seq 60); do
        if curl -fs http://127.0.0.1:7788/health/liveliness >/dev/null; then
            jq --arg key "$(cat "$conf/key")" '.env.ANTHROPIC_BASE_URL = "http://127.0.0.1:7788"
                | .env.ANTHROPIC_CUSTOM_HEADERS = "x-litellm-api-key: Bearer \($key)"
                | .env.CLAUDE_CODE_AUTO_MODE_MODEL = "handy-classifier"' "$settings" >"$tmp"
            mv "$tmp" "$settings"
            return
        fi
        sleep 1
    done
    # Never leave Claude Code pointing at a gateway that doesn't answer
    jq 'del(.env.ANTHROPIC_BASE_URL, .env.ANTHROPIC_CUSTOM_HEADERS, .env.CLAUDE_CODE_AUTO_MODE_MODEL)' "$settings" >"$tmp"
    mv "$tmp" "$settings"
    echo "The gateway didn't start (journalctl --user -u gateway); Claude Code talks to Anthropic directly" >&2
    return 1
}

# agentd (in the handy repo) for the Handy app, published at https://handy-<name>.yashanand.dev
# through a Cloudflare tunnel. Name: $AGENTD_NAME, else the last one used here, else the hostname.
# Needs ~/.cloudflared/cert.pem (from the private image, or `cloudflared tunnel login`).
# Safe to rerun: reuses the token and tunnel, rebuilds agentd and restarts it.
step_agentd() {
    local conf=~/.config/agentd name tunnel host id creds cf
    mkdir -p "$conf" ~/.local/bin ~/.cloudflared
    chmod 700 "$conf" ~/.cloudflared
    name=${AGENTD_NAME:-$(cat "$conf/name" 2>/dev/null || hostname -s)}
    echo "$name" >"$conf/name"
    [ -s "$conf/token" ] || (umask 077 && openssl rand -hex 24 >"$conf/token")
    # agentd lives in the handy repo (~/code/handy/agentd): build what's on its main
    local src=~/code/handy
    if [ -d "$src/.git" ]; then
        git -C "$src" pull --ff-only -q || echo "Couldn't pull $src; building what's checked out" >&2
    else
        git clone -q https://github.com/yashanand1910/handy "$src"
    fi
    (cd "$src/agentd" && go build -o ~/.local/bin/agentd .)
    # agentd's optional features (its settings.go), as this setup uses them
    cat >"$conf/config.json" <<'EOF'
{
  "domain": "yashanand.dev",
  "dotfiles": "~/code/dotfiles",
  "spawn": {
    "keyName": "yash-master",
    "sshKey": "~/.ssh/master",
    "bootstrap": "https://raw.githubusercontent.com/yashanand1910/dotfiles/stable/scripts/bootstrap",
    "namePrefix": "yash-"
  }
}
EOF
    ~/.local/bin/agentd install-hooks # Claude Code tells agentd about every session

    cf=$(command -v cloudflared)
    if [ ! -s ~/.cloudflared/cert.pem ]; then
        echo "No ~/.cloudflared/cert.pem: run 'cloudflared tunnel login', then rerun this step" >&2
        return 1
    fi
    tunnel=handy-$name
    host=$tunnel.yashanand.dev
    id=$("$cf" tunnel list --name "$tunnel" --output json | jq -r '.[0].id // empty')
    [ -n "$id" ] || "$cf" tunnel create "$tunnel"
    id=$("$cf" tunnel list --name "$tunnel" --output json | jq -r '.[0].id')
    creds=~/.cloudflared/$id.json
    [ -s "$creds" ] || "$cf" tunnel token --cred-file "$creds" "$tunnel"
    "$cf" tunnel route dns --overwrite-dns "$tunnel" "$host"
    cat >~/.cloudflared/handy.yml <<EOF
tunnel: $id
credentials-file: $creds
ingress:
  - hostname: $host
    service: http://127.0.0.1:7787
  - service: http_status:404
EOF

    if [ -d /run/systemd/system ]; then
        local units=~/.config/systemd/user
        mkdir -p "$units"
        cat >"$units/agentd.service" <<EOF
[Unit]
Description=agentd: Claude sessions for the Handy app

[Service]
ExecStart=%h/.local/bin/agentd
# Restarts stop agentd only, never Claude sessions it resumed in the background
KillMode=process
Restart=always
RestartSec=3

[Install]
WantedBy=default.target
EOF
        cat >"$units/handy-tunnel.service" <<EOF
[Unit]
Description=Cloudflare tunnel to agentd ($host)
After=network-online.target

[Service]
ExecStart=$cf --no-autoupdate tunnel --config %h/.cloudflared/handy.yml run
Restart=always
RestartSec=5

[Install]
WantedBy=default.target
EOF
        sudo loginctl enable-linger "$USER" # keep running without a login session
        systemctl --user daemon-reload
        systemctl --user enable handy-tunnel agentd
        systemctl --user restart handy-tunnel agentd
    elif command -v openrc-run >/dev/null; then
        openrc_service agentd "$HOME/.local/bin/agentd" ""
        openrc_service handy-tunnel "$cf" "--no-autoupdate tunnel --config $HOME/.cloudflared/handy.yml run"
    else
        echo "No systemd or OpenRC: start ~/.local/bin/agentd and the tunnel yourself" >&2
    fi

    echo "Handy: add machine '$name', URL https://$host, token in $conf/token"
}

for s in "$@"; do
    echo "==> $s"
    "step_$s"
done

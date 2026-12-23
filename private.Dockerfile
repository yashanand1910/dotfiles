# Public image plus keys and credentials. Build context is $HOME (see publish).
# No `# syntax=` line: the external frontend resolves FROM against the registry,
# skipping a freshly built local yashanand1910/dev.
FROM yashanand1910/dev:latest

ARG USER=yashanand

ENV PROMPT_CTX="dev-private"

# Setup credentials and env (since image is private)
ADD --chown=${USER}:${USER} .oh-my-zsh/custom/env.zsh .oh-my-zsh/custom/env.zsh
ADD --chown=${USER}:${USER} .ssh .ssh
ADD --chown=${USER}:${USER} .gnupg/public.key .gnupg/public.key
ADD --chown=${USER}:${USER} .gnupg/private.key .gnupg/private.key
RUN --mount=type=secret,id=github_key,uid=1000 --mount=type=secret,id=dockerhub_key,uid=1000 <<EOT
set -eux
gpg --batch --import .gnupg/public.key
gpg --batch --import .gnupg/private.key
printf "5\ny\n" | gpg --batch --yes --command-fd 0 --edit-key $(gpg --list-secret-keys --keyid-format LONG | grep sec | awk '{print $2}' | cut -d'/' -f2) trust quit
docker login -u yashanand1910 --password-stdin < /run/secrets/dockerhub_key
gh auth login -h github.com -p ssh --skip-ssh-key --with-token < /run/secrets/github_key
EOT

# Handy: agentd's shared token, the relay's APNs key (for ci/relay-lambda.sh; agentd pushes
# through the relay) and the Cloudflare login (cert.pem) that lets bootstrap create a tunnel
# per machine. Per-machine tunnel credentials stay out. The mounts are root's (mode 700), so
# even checking for a file needs sudo
RUN --mount=type=bind,source=.config/agentd,target=/tmp/agentd \
    --mount=type=bind,source=.config/handy-relay,target=/tmp/relay \
    --mount=type=bind,source=.cloudflared,target=/tmp/cloudflared <<EOT
set -eux
mkdir -p -m 700 .config/agentd .config/handy-relay .cloudflared
! sudo test -e /tmp/agentd/token || sudo install -m 600 -o ${USER} -g ${USER} /tmp/agentd/token .config/agentd/
for f in apns.p8 apns.env; do
    ! sudo test -e /tmp/relay/$f || sudo install -m 600 -o ${USER} -g ${USER} /tmp/relay/$f .config/handy-relay/
done
! sudo test -e /tmp/cloudflared/cert.pem || sudo install -m 600 -o ${USER} -g ${USER} /tmp/cloudflared/cert.pem .cloudflared/
EOT

# Replace the copied dotfiles with a real checkout (symlinks keep pointing here)
RUN rm -rf code/dotfiles && git clone git@github.com:yashanand1910/dotfiles.git code/dotfiles

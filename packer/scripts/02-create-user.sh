#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "User configuration failed at line $LINENO" >&2' ERR

: "${GIT_UID:?GIT_UID is required}"
: "${GIT_GID:?GIT_GID is required}"

echo "Creating Gitea service account"

if ! getent group git >/dev/null; then
  groupadd --gid "$GIT_GID" git
fi

if ! id git >/dev/null 2>&1; then
  useradd \
    --uid "$GIT_UID" \
    --gid git \
    --home-dir /home/git \
    --create-home \
    --shell /bin/bash \
    --comment "Gitea service account" \
    git
fi

test "$(id -u git)" = "$GIT_UID"
test "$(id -g git)" = "$GIT_GID"

usermod --lock git

install -d -o git -g git -m 0750 /var/lib/gitea
install -d -o git -g git -m 0750 /var/lib/gitea/data
install -d -o git -g git -m 0750 /var/lib/gitea/custom
install -d -o git -g git -m 0750 /var/lib/gitea/log
install -d -o git -g git -m 0750 /var/lib/gitea/repositories

install -d -o root -g git -m 0750 /etc/gitea

id git

echo "Gitea service account configured successfully"

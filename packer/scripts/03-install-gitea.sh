#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "Gitea installation failed at line $LINENO" >&2' ERR

: "${GITEA_VERSION:?GITEA_VERSION is required}"
: "${GITEA_SHA256:?GITEA_SHA256 is required}"

readonly DOWNLOAD_URL="https://dl.gitea.com/gitea/${GITEA_VERSION}/gitea-${GITEA_VERSION}-linux-amd64"

WORK_DIR=$(mktemp -d)

trap 'rm -rf -- "$WORK_DIR"' EXIT

echo "Downloading Gitea ${GITEA_VERSION}"

curl \
  --fail \
  --silent \
  --show-error \
  --location \
  --proto '=https' \
  --proto-redir '=https' \
  --retry 5 \
  --connect-timeout 15 \
  --max-time 300 \
  --output "${WORK_DIR}/gitea" \
  "$DOWNLOAD_URL"

echo "Verifying Gitea SHA256 checksum"

printf '%s  %s\n' \
  "$GITEA_SHA256" \
  "${WORK_DIR}/gitea" | sha256sum --check -

install \
  -o root \
  -g root \
  -m 0755 \
  "${WORK_DIR}/gitea" \
  /usr/local/bin/gitea

/usr/local/bin/gitea --version

/usr/local/bin/gitea --version | grep -F "$GITEA_VERSION"

echo "Gitea installed successfully"

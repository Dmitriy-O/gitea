#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "Systemd configuration failed at line $LINENO" >&2' ERR

readonly SOURCE_FILE="/tmp/gitea.service"
readonly TARGET_FILE="/etc/systemd/system/gitea.service"

echo "Installing Gitea systemd service"

test -f "$SOURCE_FILE"

install \
  -o root \
  -g root \
  -m 0644 \
  "$SOURCE_FILE" \
  "$TARGET_FILE"

rm -f "$SOURCE_FILE"

systemctl daemon-reload

systemd-analyze verify "$TARGET_FILE"

systemctl disable gitea.service

echo "Gitea systemd service installed successfully"

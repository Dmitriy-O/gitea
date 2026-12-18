#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "AMI verification failed at line $LINENO" >&2' ERR

: "${GITEA_VERSION:?GITEA_VERSION is required}"
: "${GITEA_SHA256:?GITEA_SHA256 is required}"
: "${GIT_UID:?GIT_UID is required}"
: "${GIT_GID:?GIT_GID is required}"

echo "===== Operating system ====="

# shellcheck source=/dev/null
source /etc/os-release

test "$ID" = "amzn"
test "$VERSION_ID" = "2023"
test "$(uname -m)" = "x86_64"

echo "===== Required commands ====="

for binary in git jq curl aws mount.efs mountpoint; do
  command -v "$binary"
done

echo "===== Required packages ====="

rpm -q amazon-efs-utils
rpm -q amazon-cloudwatch-agent
rpm -q amazon-ssm-agent

echo "===== Gitea binary ====="

test -x /usr/local/bin/gitea

/usr/local/bin/gitea --version

test "$(/usr/local/bin/gitea --version | awk '{print $3}')" = "$GITEA_VERSION"

printf '%s  %s\n' \
  "$GITEA_SHA256" \
  "/usr/local/bin/gitea" | sha256sum --check -

echo "===== Service account ====="

test "$(id -u git)" = "$GIT_UID"
test "$(id -g git)" = "$GIT_GID"

test "$(stat -c '%U:%G' /usr/local/bin/gitea)" = "root:root"
test "$(stat -c '%a' /usr/local/bin/gitea)" = "755"

echo "===== Directories ====="

for directory in \
  /var/lib/gitea \
  /var/lib/gitea/data \
  /var/lib/gitea/custom \
  /var/lib/gitea/log \
  /var/lib/gitea/repositories
do
  test -d "$directory"
  test "$(stat -c '%U:%G' "$directory")" = "git:git"
done

echo "===== Systemd configuration ====="

test -f /etc/systemd/system/gitea.service

systemd-analyze verify /etc/systemd/system/gitea.service

if systemctl is-active --quiet gitea.service; then
  echo "Gitea must not be running during AMI creation"
  exit 1
fi

if systemctl is-enabled --quiet gitea.service; then
  echo "Gitea must be disabled until runtime bootstrap"
  exit 1
fi

systemctl is-enabled amazon-ssm-agent

echo "===== Environment isolation ====="

test ! -e /etc/gitea/app.ini
test ! -e /root/.aws/credentials
test ! -e /home/git/.aws/credentials
test ! -e /home/ec2-user/.aws/credentials

if mountpoint -q /var/lib/gitea/repositories; then
  echo "Repository storage must not be mounted during image creation"
  exit 1
fi

echo "===== All AMI verification checks passed ====="

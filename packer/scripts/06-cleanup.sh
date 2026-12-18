#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "AMI cleanup failed at line $LINENO" >&2' ERR

echo "===== Cleaning package manager cache ====="

dnf clean all

echo "===== Removing build-specific shell history ====="

rm -f /root/.bash_history
rm -f /home/ec2-user/.bash_history
rm -f /home/git/.bash_history

echo "===== Checking cloud-init compatibility ====="

cloud-init --version

CLEAN_HELP=$(cloud-init clean --help)

echo "===== Cleaning cloud-init state ====="

if grep -q -- '--machine-id' <<< "$CLEAN_HELP"; then
  echo "Using native cloud-init machine-id cleanup"

  cloud-init clean --logs --machine-id
else
  echo "Using systemd-compatible machine-id cleanup"

  cloud-init clean --logs

  printf 'uninitialized\n' > /etc/machine-id
fi

echo "===== Verifying machine-id cleanup ====="

if [[ -s /etc/machine-id ]]; then
  grep -qx 'uninitialized' /etc/machine-id
fi

echo "===== Flushing filesystem buffers ====="

sync

echo "===== AMI cleanup completed successfully ====="

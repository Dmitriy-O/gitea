#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "AMI cleanup failed at line $LINENO" >&2' ERR

echo "Cleaning package manager cache"

dnf clean all

echo "Removing build-specific shell history"

rm -f /root/.bash_history
rm -f /home/ec2-user/.bash_history
rm -f /home/git/.bash_history

echo "Cleaning cloud-init state"

cloud-init clean --logs --machine-id

echo "Flushing filesystem buffers"

sync

echo "AMI cleanup completed successfully"

#!/usr/bin/env bash

set -Eeuo pipefail

trap 'echo "Dependency installation failed at line $LINENO" >&2' ERR

echo "Installing Gitea system dependencies"

cloud-init status --wait

dnf install -y \
  git \
  jq \
  ca-certificates \
  tar \
  gzip \
  unzip \
  shadow-utils \
  amazon-efs-utils \
  amazon-cloudwatch-agent \
  amazon-ssm-agent

systemctl enable amazon-ssm-agent

command -v git
command -v jq
command -v curl
command -v aws
command -v mount.efs

git --version
aws --version

echo "System dependencies installed successfully"

#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
ami=$ROLLBACK_AMI
[[ "$GITHUB_REF" == refs/heads/main && "$GITHUB_REPOSITORY" == Dmitriy-O/gitea ]]
[[ "$(aws sts get-caller-identity --query Arn --output text)" == arn:aws:sts::047472448571:assumed-role/gitea-apply-dev/* ]]
if [[ -z "$ami" && "$BEFORE" =~ ^[0-9a-f]{40}$ && ! "$BEFORE" =~ ^0+$ ]] &&
   git diff --quiet "$BEFORE" "$GITHUB_SHA" -- packer ansible gitea/custom .tool-versions; then
  if ! ami=$(aws ssm get-parameter --name /gitea/dev/release/ami --query Parameter.Value --output text 2>"$RUNNER_TEMP/ami-read.err"); then
    grep -q 'ParameterNotFound' "$RUNNER_TEMP/ami-read.err" || { echo "Cannot read deployed AMI" >&2; exit 1; }
    ami=""
  fi
fi
if [[ -z "$ami" ]]; then
  if ! command -v session-manager-plugin >/dev/null; then
    curl -fsSLo "$RUNNER_TEMP/ssm.deb" https://s3.amazonaws.com/session-manager-downloads/plugin/1.2.936.0/ubuntu_64bit/session-manager-plugin.deb
    echo "f042771a760edf8397c05bcd163179b60016ef2c374cab8df3d9da91e5da6200  $RUNNER_TEMP/ssm.deb" | sha256sum --check
    sudo dpkg -i "$RUNNER_TEMP/ssm.deb"
  fi
  session-manager-plugin --version
  for unit in network image-builder; do
    (cd "terragrunt/environments/dev/$unit" && terragrunt run -- apply -auto-approve -input=false)
  done
  (cd terragrunt/environments/dev/image-builder && terragrunt run -- output -json packer_inputs) > packer/infrastructure.pkrvars.json
  cd packer
  packer init .
  packer build -var-file=variables/default.pkrvars.hcl -var-file=infrastructure.pkrvars.json -var="git_sha=$GITHUB_SHA" .
  ami=$(jq -er '.builds[-1].artifact_id | split(":")[1]' manifest.json)
fi
[[ "$ami" =~ ^ami-[a-f0-9]{17}$ ]]
echo "ami=$ami" >> "$GITHUB_OUTPUT"

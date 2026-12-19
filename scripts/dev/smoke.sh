#!/usr/bin/env bash
# Read-only dev checks after forwarding 13000 -> 3000.
set -Eeuo pipefail
export AWS_REGION=us-east-1 AWS_PAGER=""
test "$(aws sts get-caller-identity --query Account --output text)" = 047472448571
[[ "$1" =~ ^i-[a-f0-9]+$ ]]
aws ec2 describe-instances --instance-ids "$1" --output json |
 jq -e '.Reservations[0].Instances[0] | .State.Name=="running" and .PublicIpAddress==null and any(.Tags[]; .Key=="Name" and .Value=="gitea-dev-probe")' >/dev/null
test "$(aws ssm describe-instance-information --filters "Key=InstanceIds,Values=$1" --query 'InstanceInformationList[0].PingStatus' --output text)" = Online
for p in /api/healthz /api/v1/version /; do
  code=$(curl -sS --max-time 8 -o /dev/null -w '%{http_code}' "http://localhost:13000$p")
  echo "$p $code"
  [[ "$code" = 200 || ( "$p" = / && "$code" = 302 ) ]]
done
curl -fsS --max-time 8 http://localhost:13000/api/v1/version | jq -e '.version=="28.4.0"'
echo "PASS: private EC2, SSM agent, health, web and version. Not an HA test."

# Verification

[Evidence for PR #1 at 7efee1e](evidence-2026-12-21.md) — dated results, limitations and live inventory instructions.

## Local checks

Use a clean checkout with Python 3.12, Git, the pinned tools, and actionlint 1.7.12. Run from the repository root. The test suite creates disposable fixtures. It does not need cloud credentials.

```bash
set -euo pipefail
python3 -m venv .venv
source .venv/bin/activate
pip install -r ansible/requirements.txt
for play in ansible/image.yml ansible/runtime/site.yml ansible/smoke.yml; do
  ansible-playbook -i localhost, --syntax-check "$play"
done
python -m unittest discover -s tests -v
packer fmt -recursive -check packer
(
  cd packer
  packer init .
  packer validate -var-file=variables/default.pkrvars.hcl -var=git_sha=1234567 \
    -var=builder_subnet_id=subnet-00000000000000000 \
    -var=builder_security_group_id=sg-00000000000000000 \
    -var=builder_instance_profile=validation-only .
)
actionlint .github/workflows/*.yml
terraform fmt -recursive -check terragrunt/_catalog/modules
terragrunt hcl fmt --check
GITEA_CI_PREVIEW=true terragrunt hcl validate --working-dir terragrunt
for module in terragrunt/_catalog/modules/*; do
  terraform -chdir="$module" init -backend=false -input=false
  terraform -chdir="$module" validate
  tflint --chdir="$module" --config="$PWD/.tflint.hcl"
  if test -d "$module/tests"; then terraform -chdir="$module" test; fi
done
trivy config --severity HIGH,CRITICAL --exit-code 1 terragrunt/_catalog/modules
```

The infrastructure tests use mock providers. The Ansible tests run real tasks against generated settings, verify cookie mode and file permissions, check log redaction and reject an untrusted database host. Trivy configuration scanning honors the documented exceptions, including SSE-S3 required by ALB delivery. The AMI filesystem scan runs inside the Packer builder and blocks fixable critical vulnerabilities.

## Acceptance in AWS

Run against dev first. Capture sanitized outputs and timestamps for the defense. No live AWS result is implied by local validation.

```bash
curl -sSI "http://$GITEA_DEV_DOMAIN/" | head
curl -fsS "https://$GITEA_DEV_DOMAIN/api/healthz"
curl -fsS "https://$GITEA_DEV_DOMAIN/api/v1/version"
curl -sS -o /dev/null -w '%{http_code}\n' "https://$GITEA_DEV_DOMAIN/metrics"
aws autoscaling describe-instance-refreshes --auto-scaling-group-name gitea-dev-asg
aws cloudwatch describe-alarms --alarm-name-prefix gitea-dev- --query 'MetricAlarms[].[AlarmName,StateValue]'
```

Expect HTTP 301 to HTTPS, a healthy response, the manifest version and public metrics HTTP 404. Verify the SHA in the footer. On a private node check that unauthenticated metrics fail and that a valid bearer token succeeds without logging the token. Confirm PostgreSQL TLS, an EFS access-point mount and object writes in the private bucket.

Create a disposable test repository, push a commit, attach a small file and note the commit SHA. Deploy a new footer through a reviewed release. Observe ASG health throughout, check the unchanged SHA and attachment after replacement, then verify the previous compatible AMI rollback path. Check dashboard graphs, saved queries, log expiry, SNS confirmation and a controlled failed-refresh event in an isolated lab. Do not induce production failures.

The optional dev probe requires `GITEA_DEV_PROBE=yes`. Its auto-start is intentionally disabled. Use SSM to run `sudo /usr/local/sbin/gitea-configure` there and forward local port 13000 to 3000. Run `ansible-playbook -i localhost, ansible/smoke.yml -e "instance_id=$INSTANCE_ID expected_version=28.4.0"`. Destroy the probe after verification.

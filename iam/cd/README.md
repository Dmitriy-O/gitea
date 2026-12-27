# Manual DEV compute release
Only for an existing healthy fleet. Never use these roles to bootstrap the account.
Review the diff, tags, AMI scan evidence, workflow trust and OIDC sub before granting access.
Require protected main and review of workflow changes. This role can change a launch
template and therefore effectively use the EC2 role. No operator/boundary policy is copied wholesale.
Create gitea-dev-fleet-release from its JSON as a customer-managed policy at path /.
Only attach to gitea-apply-dev. Existing backend permissions remain necessary.
The optional PROD read policy is NOT a deployment grant. No prod workflow or writes here.
attachments.example.json is a sample for GITEA_DEPLOYMENT_POLICIES, NOT a replacement for existing
attachments. Merge with the existing admin map, persist it on every identity run and review the plan.
For manual attachment do not separately manage the same binding without Terraform import.
Keep ENABLE_RELEASES, ENABLE_PROD_PROMOTION and ENABLE_AMI_CLEANUP false. Merge after CI.
Run fleet.yml manually from main with mode plan. It does not publish or apply but can use state locks.
Review AWS access failures, do not bypass gates. For release only, independently verify image scans
and set GITEA_APPROVED_DEV_AMI to the pinned ID; this is an attestation, not a vulnerability scanner.
The first no-op release verifies the existing fleet and only then records the AMI in SSM.
It is not a rollout test. To change AMI, review and update the workflow pin, policy image list
(retain approved rollback image), and approval variable. Never manually set the release marker.
Plan drift, missing baseline, replacements or failed checks stop the job. Inspect real AWS state
after errors. No auto-cleanup. This does not provision PROD, Packer, monitoring or GitHub trust.

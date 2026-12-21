# Application fleet

Supply a verified Ansible AMI, two private subnet IDs, the runtime profile, application SG, target group, capacity settings and rendered user data. The launch template enforces IMDSv2 and encrypted storage. The bootstrap starts CloudWatch before invoking the offline playbook. ELB health and CPU target tracking drive the ASG. Rolling refresh retains healthy capacity and uses a concrete launch template version for rollback.

Outputs include the ASG name, capacity ceiling, AMI ID, scaling policy ARN and launch template identifiers. See the [decisions](../../../../docs/decisions.md) for sizing and rollback considerations.

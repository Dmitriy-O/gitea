# Monitoring

Supply the ASG name and ceiling, ALB and target group ARN suffixes, RDS identifier, connection warning threshold, cache member IDs and EFS ID. The environment units enable the heartbeat and accept a notification email. Confirm the subscription after deployment.

Outputs identify the dashboard, KMS-encrypted SNS topic, alarms, log filters and saved queries. Instance-profile owns the three host log groups. ALB owns access logs. Network owns production flow logs. See the [runbook](../../../../docs/runbook.md).

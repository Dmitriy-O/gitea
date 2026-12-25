resource "aws_sns_topic" "operations" {
  kms_master_key_id = aws_kms_key.notifications.arn
  name              = "${local.name_prefix}-operations"

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-operations"
  })
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alert_email == null ? 0 : 1

  topic_arn = aws_sns_topic.operations.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

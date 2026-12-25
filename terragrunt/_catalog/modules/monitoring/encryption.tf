data "aws_caller_identity" "current" {}

resource "aws_kms_key" "notifications" {
  description         = "CloudWatch alarm notifications for ${local.name_prefix}"
  enable_key_rotation = true
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = ["kms:Decrypt", "kms:GenerateDataKey*"]
        Resource  = "*"
        Condition = {
          ArnLike = { "aws:SourceArn" = "arn:aws:cloudwatch:${local.region}:${data.aws_caller_identity.current.account_id}:alarm:${local.name_prefix}-*" }
        }
      }
    ]
  })
}

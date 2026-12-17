data "aws_iam_policy_document" "storage" {
  statement {
    sid    = "ReadApplicationBucketMetadata"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads"
    ]

    resources = [
      var.s3_bucket_arn
    ]
  }

  statement {
    sid    = "ManageApplicationObjects"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:AbortMultipartUpload",
      "s3:ListMultipartUploadParts"
    ]

    resources = [
      "${var.s3_bucket_arn}/*"
    ]
  }

  statement {
    sid    = "MountGiteaRepositories"
    effect = "Allow"

    actions = [
      "elasticfilesystem:ClientMount",
      "elasticfilesystem:ClientWrite"
    ]

    resources = [
      var.efs_file_system_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "elasticfilesystem:AccessPointArn"

      values = [
        var.efs_access_point_arn
      ]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["true"]
    }
  }
}

resource "aws_iam_role_policy" "storage" {
  name = "${local.name_prefix}-storage"

  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.storage.json
}

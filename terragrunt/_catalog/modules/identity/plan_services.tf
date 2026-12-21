resource "aws_iam_role_policy" "plan_services_read" {
  name = "${var.project_name}-plan-services-read"
  role = aws_iam_role.github["plan"].id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ReadRegionalParameterMetadata"
        Effect   = "Allow"
        Action   = ["ssm:DescribeParameters"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      },
      {
        Sid    = "ReadGiteaApplicationParameters"
        Effect = "Allow"

        Action = [
          "ssm:GetParameter",
          "ssm:ListTagsForResource"
        ]

        Resource = flatten([
          for environment in ["dev", "prod"] : [
            for parameter in [
              "database_host",
              "database_port",
              "database_name",
              "database_username",
              "cache_host",
              "cache_port",
              "s3_bucket",
              "efs_file_system_id",
              "efs_access_point_id",
              "application_port",
              "environment"
            ] :
            "arn:aws:ssm:us-east-1:047472448571:parameter/gitea/${environment}/app/${parameter}"
          ]
        ])
      },
      {
        Sid    = "ReadApplicationBucketConfiguration"
        Effect = "Allow"

        Action = [
          "s3:GetBucketLocation",
          "s3:GetBucketVersioning",
          "s3:GetBucketTagging",
          "s3:GetBucketPolicy",
          "s3:GetBucketPolicyStatus",
          "s3:GetBucketPublicAccessBlock",
          "s3:GetBucketOwnershipControls",
          "s3:GetBucketAcl",
          "s3:GetBucketCORS",
          "s3:GetBucketLogging",
          "s3:GetBucketWebsite",
          "s3:GetBucketNotification",
          "s3:GetBucketObjectLockConfiguration",
          "s3:GetEncryptionConfiguration",
          "s3:GetLifecycleConfiguration",
          "s3:GetReplicationConfiguration",
          "s3:GetAccelerateConfiguration",
          "s3:GetBucketRequestPayment",
          "s3:ListBucket"
        ]

        Resource = [
          "arn:aws:s3:::gitea-dev-alb-logs-047472448571-us-east-1",
          "arn:aws:s3:::gitea-prod-alb-logs-047472448571-us-east-1",
          "arn:aws:s3:::gitea-dev-objects-047472448571-us-east-1",
          "arn:aws:s3:::gitea-prod-objects-047472448571-us-east-1"
        ]
      },

      {
        Sid      = "ReadDeploymentBoundaries"
        Effect   = "Allow"
        Action   = ["iam:GetPolicy", "iam:GetPolicyVersion", "iam:ListPolicyTags"]
        Resource = ["arn:aws:iam::047472448571:policy/GiteaDevRuntimeBoundary", "arn:aws:iam::047472448571:policy/GiteaImageBuilderBoundary"]
      },
      {
        Sid    = "ReadProjectRoleConfiguration"
        Effect = "Allow"

        Action = [
          "iam:GetRole",
          "iam:GetRolePolicy",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:ListRoleTags",
          "iam:ListInstanceProfilesForRole"
        ]

        Resource = [
          "arn:aws:iam::047472448571:role/gitea-dev-*",
          "arn:aws:iam::047472448571:role/gitea-prod-*"
        ]
      },

      {
        Sid    = "ReadProjectInstanceProfiles"
        Effect = "Allow"

        Action = [
          "iam:GetInstanceProfile",
          "iam:ListInstanceProfileTags"
        ]

        Resource = [
          "arn:aws:iam::047472448571:instance-profile/gitea-dev-*",
          "arn:aws:iam::047472448571:instance-profile/gitea-prod-*"
        ]
      },

      {
        Sid    = "ReadSecretMetadataOnly"
        Effect = "Allow"

        Action = [
          "secretsmanager:DescribeSecret",
          "secretsmanager:ListSecretVersionIds",
          "secretsmanager:GetResourcePolicy"
        ]

        Resource = [
          "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/dev/*",
          "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/prod/*"
        ]
      },

      {
        Sid    = "ReadMonitoringConfiguration"
        Effect = "Allow"

        Action = [
          "logs:DescribeLogGroups",
          "logs:DescribeMetricFilters", "logs:DescribeQueryDefinitions", "logs:DescribeResourcePolicies",
          "cloudwatch:GetDashboard", "events:DescribeRule", "events:ListTargetsByRule", "events:ListTagsForResource",
          "sns:GetTopicAttributes", "sns:GetSubscriptionAttributes", "sns:ListTagsForResource",
          "kms:DescribeKey", "kms:GetKeyPolicy", "kms:ListResourceTags", "kms:GetKeyRotationStatus",
          "ec2:DescribeFlowLogs",
          "cloudwatch:DescribeAlarms",
          "cloudwatch:DescribeAlarmsForMetric",
          "cloudwatch:ListTagsForResource"
        ]

        Resource = "*"

        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      },

      {
        Sid    = "ReadProjectLogGroupTags"
        Effect = "Allow"

        Action = [
          "logs:ListTagsForResource",
          "logs:ListTagsLogGroup"
        ]

        Resource = [
          "arn:aws:logs:us-east-1:047472448571:log-group:/aws/events/gitea-*",
          "arn:aws:logs:us-east-1:047472448571:log-group:/aws/lambda/gitea-*",
          "arn:aws:logs:us-east-1:047472448571:log-group:/gitea/dev/*",
          "arn:aws:logs:us-east-1:047472448571:log-group:/gitea/prod/*"
        ]
      },

      {
        Sid      = "ReadGiteaLambdaMetadata"
        Effect   = "Allow"
        Action   = ["lambda:GetFunction", "lambda:GetFunctionConfiguration", "lambda:GetPolicy", "lambda:ListVersionsByFunction", "lambda:ListTags", "lambda:GetFunctionCodeSigningConfig"]
        Resource = "arn:aws:lambda:us-east-1:047472448571:function:gitea-*"
      },
      {
        Sid    = "ReadCertificateMetadata"
        Effect = "Allow"

        Action = [
          "acm:DescribeCertificate",
          "acm:ListTagsForCertificate"
        ]

        Resource = [
          "arn:aws:acm:us-east-1:047472448571:certificate/*"
        ]
      }
    ]
  })
}

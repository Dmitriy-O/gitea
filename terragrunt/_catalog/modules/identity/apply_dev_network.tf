resource "aws_iam_role_policy" "apply_dev_network" {
  name = "${var.project_name}-apply-dev-network"

  role = aws_iam_role.github["apply-dev"].id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadDevelopmentNetwork"
        Effect = "Allow"

        Action = [
          "ec2:DescribeAccountAttributes",
          "ec2:DescribeAddresses",
          "ec2:DescribeAddressesAttribute",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeDhcpOptions",
          "ec2:DescribeInternetGateways",
          "ec2:DescribeManagedPrefixLists",
          "ec2:DescribeNatGateways",
          "ec2:DescribeNetworkAcls",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DescribePrefixLists",
          "ec2:DescribeRouteTables",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSubnets",
          "ec2:DescribeTags",
          "ec2:DescribeVpcAttribute",
          "ec2:DescribeVpcEndpoints",
          "ec2:DescribeVpcEndpointServices",
          "ec2:DescribeVpcs"
        ]

        Resource = "*"

        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = "us-east-1"
          }
        }
      },

      {
        Sid    = "ManageDevelopmentNetworkMetadata"
        Effect = "Allow"

        Action = [
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]

        Resource = [
          "arn:aws:ec2:us-east-1:047472448571:vpc/*",
          "arn:aws:ec2:us-east-1:047472448571:subnet/*"
        ]

        Condition = {
          StringEquals = {
            "aws:RequestedRegion"         = "us-east-1"
            "ec2:ResourceTag/Project"     = var.project_name
            "ec2:ResourceTag/Environment" = "dev"
            "ec2:ResourceTag/ManagedBy"   = "Terraform"
          }

          "ForAllValues:StringEquals" = {
            "aws:TagKeys" = [
              "Deployment",
              "Release",
              "Component"
            ]
          }

          Null = {
            "aws:TagKeys" = "false"
          }
        }
      }
    ]
  })
}

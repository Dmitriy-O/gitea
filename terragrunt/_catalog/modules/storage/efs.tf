resource "aws_efs_file_system" "repositories" {
  creation_token = "${local.name_prefix}-repositories"

  encrypted = true

  performance_mode = "generalPurpose"
  throughput_mode  = "bursting"

  tags = {
    Name      = "${local.name_prefix}-repositories"
    Component = "storage"
  }
}

resource "aws_efs_mount_target" "this" {
  for_each = var.application_subnets

  file_system_id = aws_efs_file_system.repositories.id

  subnet_id = each.value

  security_groups = [
    var.efs_security_group_id
  ]
}

resource "aws_efs_access_point" "git" {
  file_system_id = aws_efs_file_system.repositories.id

  posix_user {
    uid = var.git_uid
    gid = var.git_gid
  }

  root_directory {
    path = "/repositories"

    creation_info {
      owner_uid   = var.git_uid
      owner_gid   = var.git_gid
      permissions = "0750"
    }
  }

  tags = {
    Name      = "${local.name_prefix}-git-access-point"
    Component = "storage"
  }
}

resource "aws_efs_file_system_policy" "this" {
  file_system_id = aws_efs_file_system.repositories.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid       = "DenyUnencryptedTransport"
        Effect    = "Deny"
        Principal = "*"

        Action = [
          "elasticfilesystem:ClientMount",
          "elasticfilesystem:ClientWrite",
          "elasticfilesystem:ClientRootAccess"
        ]

        Resource = aws_efs_file_system.repositories.arn

        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid       = "DenyRootAccess"
        Effect    = "Deny"
        Principal = "*"
        Action    = "elasticfilesystem:ClientRootAccess"
        Resource  = aws_efs_file_system.repositories.arn
      }
    ]
  })
}

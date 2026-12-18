source "amazon-ebs" "gitea" {
  region = var.aws_region

  ami_name        = local.ami_name
  ami_description = "Gitea ${var.gitea_version} Golden AMI"

  instance_type = var.instance_type

  source_ami_filter {
    filters = {
      name                = "al2023-ami-2023.*-kernel-6.12-x86_64"
      architecture        = "x86_64"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
      state               = "available"
    }

    owners      = ["amazon"]
    most_recent = true
  }

  subnet_id                   = var.builder_subnet_id
  security_group_id           = var.builder_security_group_id
  associate_public_ip_address = true

  iam_instance_profile = var.builder_instance_profile

  communicator              = "ssh"
  ssh_username              = "ec2-user"
  ssh_interface             = "session_manager"
  temporary_key_pair_name   = "gitea-packer-${local.build_timestamp}"
  ssh_clear_authorized_keys = true
  ssh_timeout               = "10m"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 12
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = merge(local.common_tags, {
    Name = local.ami_name
  })

  snapshot_tags = local.common_tags

  run_tags = merge(local.common_tags, {
    Name    = "${var.project_name}-packer-builder"
    Purpose = "TemporaryBuilder"
  })
}

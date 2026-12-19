resource "aws_launch_template" "this" {
  name_prefix = "${local.name_prefix}-app-"

  description = "Gitea application launch template."

  image_id      = var.ami_id
  instance_type = var.instance_type

  update_default_version = true

  iam_instance_profile {
    name = var.instance_profile_name
  }

  network_interfaces {
    device_index                = 0
    associate_public_ip_address = false
    delete_on_termination       = true

    security_groups = [
      var.security_group_id
    ]
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1

    instance_metadata_tags = "disabled"
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type = "gp3"
      volume_size = var.root_volume_size

      encrypted             = true
      delete_on_termination = true
    }
  }

  monitoring {
    enabled = false
  }

  user_data = base64encode(var.user_data)

  tag_specifications {
    resource_type = "instance"

    tags = local.instance_tags
  }

  tag_specifications {
    resource_type = "volume"

    tags = local.instance_tags
  }

  tags = {
    Name = "${local.name_prefix}-launch-template"
  }

  lifecycle {
    create_before_destroy = true
  }
}

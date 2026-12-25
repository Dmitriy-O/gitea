mock_provider "aws" {}

variables {
  project_name           = "gitea"
  environment            = "dev"
  ami_id                 = "ami-0123456789abcdef0"
  application_subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  security_group_id      = "sg-0123456789abcdef0"
  instance_profile_name  = "gitea-dev-ec2"
  target_group_arn       = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/gitea-dev-app/0123456789abcdef"
  min_size               = 1
  desired_capacity       = 1
  max_size               = 2
  user_data              = "#!/bin/bash\nexit 0\n"
}

run "release_template" {
  command = plan

  assert {
    condition = (
      aws_launch_template.this.image_id == var.ami_id &&
      one(aws_launch_template.this.metadata_options).http_tokens == "required" &&
      tostring(one(aws_launch_template.this.network_interfaces).associate_public_ip_address) == "false"
    )
    error_message = "Expected selected AMI, IMDSv2 and no public IP."
  }
}

run "rolling_release" {
  command = plan

  assert {
    condition = (
      aws_autoscaling_group.this.health_check_type == "ELB" &&
      one(aws_autoscaling_group.this.instance_refresh).strategy == "Rolling" &&
      one(one(aws_autoscaling_group.this.instance_refresh).preferences).auto_rollback &&
      one(one(aws_autoscaling_group.this.instance_refresh).preferences).min_healthy_percentage == 100
    )
    error_message = "Review ASG health and rollback settings."
  }
}

run "reject_single_node_prod" {
  command = plan

  variables {
    environment = "prod"
  }

  expect_failures = [aws_autoscaling_group.this]
}

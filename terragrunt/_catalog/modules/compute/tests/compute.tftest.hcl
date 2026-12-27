mock_provider "aws" {}

variables {
  project_name           = "gitea"
  environment            = "dev"
  ami_id                 = "ami-0123456789abcdef0"
  application_subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  security_group_id      = "sg-0123456789abcdef0"
  instance_profile_name  = "gitea-dev-ec2"
  target_group_arn       = "arn:aws:elasticloadbalancing:us-east-1:047472448571:targetgroup/gitea-dev-app/0123456789abcdef"
  min_size               = 1
  desired_capacity       = 1
  max_size               = 2
  user_data              = "#!/bin/bash\nexit 0"
}

run "private_disposable_node" {
  command = plan
  variables {
    user_data = templatefile("templates/runtime.sh.tftpl", {
      cloudwatch_config      = templatefile("templates/cloudwatch.json.tftpl", { environment = "dev" })
      environment            = "dev"
      domain                 = "git.example.org"
      auto_start             = "true"
      parameter_path         = "/gitea/dev/app"
      database_secret_arn    = "database-reference"
      application_secret_arn = "security-reference"
      cache_secret_arn       = "cache-reference"
      metrics_secret_arn     = "metrics-reference"
    })
  }
  assert {
    condition = (
      aws_launch_template.this.metadata_options[0].http_tokens == "required" &&
      !one(aws_launch_template.this.network_interfaces).associate_public_ip_address &&
      one(aws_launch_template.this.block_device_mappings).ebs[0].encrypted &&
      length(var.user_data) < 16384 &&
      strcontains(var.user_data, "/opt/gitea-ansible/bin/ansible-playbook") &&
      !strcontains(var.user_data, "PASSWD")
    )
    error_message = "Bootstrap must use the private, encrypted offline Ansible image."
  }
  assert {
    condition = (
      aws_autoscaling_group.this.health_check_type == "ELB" &&
      aws_autoscaling_group.this.instance_refresh[0].preferences[0].auto_rollback &&
      aws_autoscaling_group.this.instance_refresh[0].preferences[0].min_healthy_percentage == 100
    )
    error_message = "Keep healthy nodes through refresh and enable rollback."
  }
}

run "prod_needs_two_nodes" {
  command = plan
  variables {
    environment = "prod"
  }
  expect_failures = [aws_autoscaling_group.this]
}

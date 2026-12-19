terraform {
  required_version = ">= 1.10.0, < 2.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "subnet" { type = string }
variable "sg" { type = string }
variable "profile" { type = string }
variable "runtime" { type = string }
variable "ami" { type = string }

data "aws_ami" "lab" {
  owners = ["self"]
  filter {
    name   = "image-id"
    values = [var.ami]
  }
}

resource "aws_instance" "lab" {
  ami                         = data.aws_ami.lab.id
  instance_type               = "t3.micro"
  subnet_id                   = var.subnet
  vpc_security_group_ids      = [var.sg]
  iam_instance_profile        = var.profile
  associate_public_ip_address = false
  user_data                   = var.runtime
  user_data_replace_on_change = true
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  root_block_device {
    encrypted             = true
    delete_on_termination = true
    volume_type           = "gp3"
  }
  tags = {
    Name    = "gitea-dev-probe"
    Purpose = "DevSmokeTest"
  }
  lifecycle {
    precondition {
      condition     = !data.aws_ami.lab.public && data.aws_ami.lab.architecture == "x86_64" && lookup(data.aws_ami.lab.tags, "Project", "") == "gitea" && var.profile == "gitea-dev-ec2"
      error_message = "Expected a private Gitea image and the dev runtime profile."
    }
  }
}

output "instance_id" { value = aws_instance.lab.id }

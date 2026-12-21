output "launch_template_id" {
  description = "Application launch template ID."
  value       = aws_launch_template.this.id
}

output "launch_template_name" {
  description = "Application launch template name."
  value       = aws_launch_template.this.name
}

output "launch_template_version" {
  description = "Latest launch template version."
  value       = aws_launch_template.this.latest_version
}

output "autoscaling_group_name" {
  description = "Gitea Auto Scaling Group name."
  value       = aws_autoscaling_group.this.name
}

output "autoscaling_group_arn" {
  description = "Gitea Auto Scaling Group ARN."
  value       = aws_autoscaling_group.this.arn
}

output "scaling_policy_arn" {
  description = "CPU target tracking policy ARN."
  value       = aws_autoscaling_policy.cpu.arn
}

output "ami_id" {
  description = "Configured application Golden AMI."
  value       = var.ami_id
}

output "max_size" {
  description = "Configured upper bound for the capacity alarm."
  value       = aws_autoscaling_group.this.max_size
}

output "builder_subnet_id" {
  description = "Public subnet used by temporary Packer instances."
  value       = local.builder_subnet_id
}

output "builder_security_group_id" {
  description = "Dedicated Packer security group ID."
  value       = aws_security_group.builder.id
}

output "builder_instance_profile" {
  description = "Packer EC2 instance profile name."
  value       = aws_iam_instance_profile.builder.name

  depends_on = [
    aws_iam_role_policy.ssm
  ]
}

output "builder_instance_profile_arn" {
  description = "Packer EC2 instance profile ARN."
  value       = aws_iam_instance_profile.builder.arn
}

output "builder_role_arn" {
  description = "Packer builder IAM role ARN."
  value       = aws_iam_role.builder.arn
}

output "packer_inputs" {
  description = "Environment-specific variables consumed by Packer."

  value = {
    builder_subnet_id         = local.builder_subnet_id
    builder_security_group_id = aws_security_group.builder.id
    builder_instance_profile  = aws_iam_instance_profile.builder.name
  }

  depends_on = [
    aws_iam_role_policy.ssm,
    aws_vpc_security_group_egress_rule.https
  ]
}

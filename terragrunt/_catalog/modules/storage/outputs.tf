output "efs_file_system_id" {
  description = "EFS filesystem ID."
  value       = aws_efs_file_system.repositories.id
}

output "efs_file_system_arn" {
  description = "EFS filesystem ARN."
  value       = aws_efs_file_system.repositories.arn
}

output "efs_dns_name" {
  description = "EFS filesystem DNS name."
  value       = aws_efs_file_system.repositories.dns_name
}

output "efs_access_point_id" {
  description = "EFS access point ID for Gitea."
  value       = aws_efs_access_point.git.id
}

output "efs_access_point_arn" {
  description = "EFS access point ARN."
  value       = aws_efs_access_point.git.arn
}

output "efs_mount_target_ids" {
  description = "Mount target IDs indexed by availability zone."

  value = {
    for az, target in aws_efs_mount_target.this :
    az => target.id
  }
}

output "s3_bucket_name" {
  description = "Gitea application object storage bucket."
  value       = aws_s3_bucket.objects.id
}

output "s3_bucket_arn" {
  description = "Gitea object storage bucket ARN."
  value       = aws_s3_bucket.objects.arn
}

output "s3_bucket_region" {
  description = "AWS region containing object storage."
  value       = data.aws_region.current.region
}

output "git_uid" {
  description = "Gitea Linux user ID."
  value       = var.git_uid
}

output "git_gid" {
  description = "Gitea Linux group ID."
  value       = var.git_gid
}

output "alb_arn" {
  description = "Application Load Balancer ARN."
  value       = aws_lb.this.arn
}

output "alb_dns_name" {
  description = "AWS-generated load balancer DNS name."
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Canonical hosted zone ID for DNS alias records."
  value       = aws_lb.this.zone_id
}

output "alb_arn_suffix" {
  description = "ALB ARN suffix used by CloudWatch metrics."
  value       = aws_lb.this.arn_suffix
}

output "target_group_arn" {
  description = "Target group ARN consumed by the Auto Scaling Group."
  value       = aws_lb_target_group.application.arn
}

output "target_group_arn_suffix" {
  description = "Target group ARN suffix for monitoring and scaling."
  value       = aws_lb_target_group.application.arn_suffix
}

output "https_listener_arn" {
  description = "HTTPS listener ARN."
  value       = try(aws_lb_listener.https[0].arn, null)
}

output "http_listener_arn" {
  description = "HTTP redirect listener ARN."
  value       = try(aws_lb_listener.http[0].arn, null)
}

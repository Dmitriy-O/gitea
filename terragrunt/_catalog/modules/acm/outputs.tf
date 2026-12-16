output "certificate_arns" {
  description = "ACM certificate ARNs by environment."

  value = {
    for env, certificate in aws_acm_certificate.this :
    env => certificate.arn
  }
}

output "certificate_domains" {
  description = "Certificate domain names by environment."

  value = {
    for env, certificate in aws_acm_certificate.this :
    env => certificate.domain_name
  }
}

output "certificate_statuses" {
  description = "Current ACM certificate statuses."

  value = {
    for env, certificate in aws_acm_certificate.this :
    env => certificate.status
  }
}

output "dns_validation_records" {
  description = "Permanent DNS validation records required by ACM."

  value = {
    for env, certificate in aws_acm_certificate.this :
    env => [
      for record in certificate.domain_validation_options : {
        name  = record.resource_record_name
        type  = record.resource_record_type
        value = record.resource_record_value
      }
    ]
  }
}

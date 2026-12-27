# Network access

Supply the VPC ID, project, environment and application port. The public ALB accepts 80 and 443. Only the ALB group can reach the private application port. The application group can reach PostgreSQL, Valkey and EFS on 5432, 6379 and 2049. HTTPS egress supports AWS APIs via NAT. The database initializer uses the same application group. Outputs expose each security group ID for dependent units.

resource "aws_elasticache_subnet_group" "this" {
  name        = "${local.cache_name}-subnets"
  description = "Private subnets for Gitea Valkey."

  subnet_ids = var.subnet_ids

  tags = {
    Name = "${local.cache_name}-subnets"
  }
}

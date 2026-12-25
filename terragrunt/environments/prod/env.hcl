locals {
  manage_dev_boundaries = false
  environment           = "prod"

  vpc_cidr = "10.200.0.0/16"

  availability_zones = [
    "us-east-1a",
    "us-east-1b",
  ]

  nat_mode = "per_az"
}

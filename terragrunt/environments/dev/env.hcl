locals {
  manage_dev_boundaries = false
  environment           = "dev"

  vpc_cidr = "10.100.0.0/16"

  availability_zones = [
    "us-east-1a",
    "us-east-1b",
  ]

  nat_mode = "single"
}

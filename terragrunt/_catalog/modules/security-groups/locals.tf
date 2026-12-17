locals {
  name_prefix = "${var.project_name}-${var.environment}"

  security_groups = {
    alb = {
      description = "Public application load balancer"
    }

    app = {
      description = "Private Gitea application instances"
    }

    database = {
      description = "PostgreSQL database"
    }

    redis = {
      description = "Valkey cache and session storage"
    }

    efs = {
      description = "Shared EFS repository storage"
    }
  }

  internal_connections = {
    alb_to_app = {
      source      = "alb"
      destination = "app"
      port        = var.application_port
      description = "ALB to Gitea"
    }

    app_to_database = {
      source      = "app"
      destination = "database"
      port        = 5432
      description = "Gitea to PostgreSQL"
    }

    app_to_redis = {
      source      = "app"
      destination = "redis"
      port        = 6379
      description = "Gitea to Valkey"
    }

    app_to_efs = {
      source      = "app"
      destination = "efs"
      port        = 2049
      description = "Gitea to EFS"
    }
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url = var.github_oidc_url

  client_id_list = [
    var.oidc_client_id
  ]

  tags = {
    Name = "${var.project_name}-github-oidc"
  }

  lifecycle {
    prevent_destroy = true
  }
}

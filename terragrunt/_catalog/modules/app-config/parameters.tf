resource "aws_ssm_parameter" "application" {
  for_each = local.parameters

  name = "${local.parameter_path}/${each.key}"

  description = "Gitea ${var.environment} application setting: ${each.key}"

  type = "String"
  tier = "Standard"

  value = each.value

  tags = {
    Name      = "${local.name_prefix}-${each.key}"
    Component = "application"
  }
}

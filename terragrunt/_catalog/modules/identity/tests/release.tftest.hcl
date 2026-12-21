mock_provider "aws" {}

variables {
  project_name         = "gitea"
  github_owner         = "Dmitriy-O"
  github_repository    = "gitea"
  github_owner_id      = "111111"
  github_repository_id = "222222"
  state_bucket_name    = "gitea-test-state"
}

run "separate_deployment_subjects" {
  command = plan

  assert {
    condition = (
      local.github_roles["apply-dev"].subject == "ref:refs/heads/main" &&
      local.github_roles["apply-prod"].subject == "environment:prod" &&
      local.github_roles["plan"].subject == "environment:plan"
    )
    error_message = "Review GitHub trust subjects before changing the deployment contract."
  }
}

run "state_access_separation" {
  command = plan

  assert {
    condition = (
      !local.state_access["plan"].writable &&
      local.state_access["apply-dev"].writable &&
      local.state_access["apply-prod"].writable &&
      local.state_access["apply-dev"].environments == ["dev"] &&
      local.state_access["apply-prod"].environments == ["prod"]
    )
    error_message = "Do not grant plan state writes or mix deployment environments."
  }
}

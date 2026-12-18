terraform {
  required_providers {
    azuredevops = { source = "microsoft/azuredevops" }
  }
}

variable "name" { type = string }
variable "project_id" { type = string }
variable "reviewers" { type = number }

resource "azuredevops_git_repository" "this" {
  project_id     = var.project_id
  name           = var.name
  default_branch = "refs/heads/main"
  initialization { init_type = "Clean" }
  lifecycle { prevent_destroy = true }
}

# Seed once, then let the team own edits through pull requests.
resource "azuredevops_git_repository_file" "guide" {
  repository_id = azuredevops_git_repository.this.id
  file          = "START-HERE.md"
  content       = "# ${var.name}\n\nCreate a feature branch, run the starter pipeline and submit a pull request. Ask a teammate to review your latest changes.\n"
  branch        = azuredevops_git_repository.this.default_branch
  lifecycle { ignore_changes = [content] }
}

resource "azuredevops_git_repository_file" "pipeline" {
  repository_id = azuredevops_git_repository.this.id
  file          = "azure-pipelines.yml"
  content       = file("${path.module}/starter.yml")
  branch        = azuredevops_git_repository.this.default_branch
  depends_on    = [azuredevops_git_repository_file.guide]
  lifecycle { ignore_changes = [content] }
}

resource "azuredevops_build_definition" "check" {
  project_id = var.project_id
  name       = "check-${var.name}"
  ci_trigger { use_yaml = true }
  repository {
    repo_type   = "TfsGit"
    repo_id     = azuredevops_git_repository.this.id
    branch_name = azuredevops_git_repository.this.default_branch
    yml_path    = "azure-pipelines.yml"
  }
  depends_on = [azuredevops_git_repository_file.pipeline]
}

resource "azuredevops_branch_policy_min_reviewers" "main" {
  project_id = var.project_id
  enabled    = true
  blocking   = true
  settings {
    reviewer_count                         = var.reviewers
    submitter_can_vote                     = false
    last_pusher_cannot_approve              = true
    on_push_reset_approved_votes           = true
    allow_completion_with_rejects_or_waits = false
    scope {
      repository_id  = azuredevops_git_repository.this.id
      repository_ref = "refs/heads/main"
      match_type     = "Exact"
    }
  }
  depends_on = [azuredevops_git_repository_file.pipeline]
}

output "url" { value = azuredevops_git_repository.this.remote_url }

terraform {
  required_providers {
    azuredevops = { source = "microsoft/azuredevops" }
  }
}

variable "name" { type = string }
variable "environments" { type = set(string) }

resource "azuredevops_project" "this" {
  name               = var.name
  visibility         = "private"
  version_control    = "Git"
  work_item_template = "Agile"

  lifecycle { prevent_destroy = true }
}

resource "azuredevops_environment" "stage" {
  for_each   = var.environments
  project_id = azuredevops_project.this.id
  name       = each.key
}

output "id" { value = azuredevops_project.this.id }
output "environments" { value = keys(azuredevops_environment.stage) }

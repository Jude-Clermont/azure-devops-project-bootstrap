terraform {
  required_version = ">= 1.9, < 2.0"
  backend "azurerm" {}
  required_providers {
    azuredevops = {
      source  = "microsoft/azuredevops"
      version = ">= 1.7.0, < 2.0.0"
    }
  }
}

provider "azuredevops" {
  org_service_url = "https://dev.azure.com/${var.organisation}"
}

variable "organisation" { type = string }
variable "project_name" { type = string }

variable "repositories" {
  type    = set(string)
  default = ["infrastructure", "application", "pipeline-templates"]
  validation {
    condition     = length(var.repositories) > 0 && alltrue([for r in var.repositories : can(regex("^[a-z][a-z0-9-]{1,38}[a-z0-9]$", r)) && r != lower(var.project_name)])
    error_message = "Use distinct lowercase repository slugs of 3-40 characters. The project name is reserved."
  }
}

variable "environments" {
  type    = set(string)
  default = ["dev", "test", "prod"]
}

variable "reviewers" {
  type    = number
  default = 1
  validation {
    condition     = contains([1, 2, 3], var.reviewers)
    error_message = "Choose one to three independent reviewers."
  }
}

module "project" {
  source       = "./modules/project"
  name         = var.project_name
  environments = var.environments
}

module "repository" {
  for_each   = var.repositories
  source     = "./modules/repository"
  project_id = module.project.id
  name       = each.key
  reviewers  = var.reviewers
}

output "project_url" {
  value = "https://dev.azure.com/${var.organisation}/${var.project_name}"
}

output "repositories" {
  value = { for name, repo in module.repository : name => repo.url }
}

output "environments" {
  value = module.project.environments
}

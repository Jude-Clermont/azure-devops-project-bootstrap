mock_provider "azuredevops" {}

variables {
  organisation = "example-org"
  project_name = "sample-service"
}

run "default_launch" {
  command = plan
  assert {
    condition     = length(module.repository) == 3 && contains(keys(module.repository), "infrastructure")
    error_message = "Expected the three default repositories."
  }
  assert {
    condition     = output.environments == tolist(["dev", "prod", "test"]) || join(",", output.environments) == "dev,prod,test"
    error_message = "Missing default environments."
  }
}

run "custom_launch" {
  command = plan
  variables {
    repositories = ["web", "api"]
    environments = ["sandbox"]
    reviewers    = 2
  }
  assert {
    condition     = length(module.repository) == 2 && length(output.environments) == 1
    error_message = "Custom configuration was ignored."
  }
}

run "reserved_name" {
  command = plan
  variables {
    repositories = ["sample-service"]
  }
  expect_failures = [var.repositories]
}

run "self_approval_guard" {
  command = plan
  variables {
    reviewers = 0
  }
  expect_failures = [var.reviewers]
}

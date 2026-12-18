# Azure DevOps project bootstrap

[![Validate](https://github.com/Jude-Clermont/azure-devops-project-bootstrap/actions/workflows/validate.yml/badge.svg)](https://github.com/Jude-Clermont/azure-devops-project-bootstrap/actions/workflows/validate.yml)

Launch a private Azure DevOps project from a workstation with no existing pipeline, Terraform state file or storage account. The starting point is an Azure subscription and an Azure DevOps organisation.

**[Run the walkthrough](RUNBOOK.md) · [State storage](state.bicep) · [Project module](modules/project) · [Repository module](modules/repository)**

## The first deployment

Terraform needs its backend before it can manage project resources. A small Bicep deployment creates storage through Azure Resource Manager. Terraform then writes its first state directly to Azure Blob Storage.

```mermaid
flowchart TD
  A[Operator runs launch.sh] --> B[Check subscription and create resource group]
  B --> C[Bicep creates storage and container access]
  C --> D{Can the operator reach the container?}
  D -->|No| E[Stop before Terraform]
  D -->|Yes| F[Initialise remote state and review plan]
  F -->|Confirm project| G[Private Azure DevOps project]
  G --> H[Dev, test and prod environments]
  G --> I[Seed Git repositories]
  I --> J[Register starter pipelines and require review]
```

## What the default example delivers

| Resource | Default behaviour |
|---|---|
| State store | Dedicated UK South account, HTTPS, Entra access, one allowed public IPv4 address, versioning and 14-day soft deletion |
| Terraform state | One project-wide key per organisation and project, independent of later workload state |
| Azure DevOps project | Private Git project with Agile work tracking |
| Repositories | infrastructure, application and pipeline-templates, alongside the service-created default repository |
| Pipeline | A registered checkout smoke test in each managed repository |
| Review | One independent reviewer on each managed main branch, with approval reset after pushes |
| Environments | dev, test and prod, ready for project-specific checks |

## Try it without credentials

Run from a Bash shell with GNU coreutils. The preview only prints the resource names and state path. The test uses local substitutes for cloud commands.

```bash
export ORG=example-org PROJECT=sample-service
export SUBSCRIPTION_ID=00000000-0000-0000-0000-000000000000
bash launch.sh preview
bash test.sh
```

For real usage, follow the [operator walkthrough](RUNBOOK.md). The project bootstrap is separate from [the landing zone deployment](https://github.com/Jude-Clermont/azure-enterprise-landing-zone). A team can bring that code into its infrastructure repository after creating the project. No subscription deployment permissions are granted to the starter pipelines.

## Verification and contributions

GitHub Actions compiles Bicep, checks the shell sequence, validates Terraform and runs mocked plans. Live Azure and Azure DevOps provisioning requires a sandbox acceptance run. Fork, branch and submit a pull request with test evidence. Keep all organisation-specific values, state, credentials and plan files outside the public repository.

# Launch and hand over a project

## 1. Confirm the prerequisites

Use Linux or WSL with Bash, GNU coreutils, Python 3, Azure CLI with Bicep and Terraform 1.12.2. Work from a private copy on a trusted workstation. For example, run the following in WSL.

```bash
git clone https://github.com/Jude-Clermont/azure-devops-project-bootstrap.git
cd azure-devops-project-bootstrap
az bicep version
terraform version
bash test.sh
```

* Use an existing Azure DevOps Services organisation with an unused project name and initial branch set to main. Check Organisation settings → Repositories → Settings. The identity must be able to create projects, manage repos, contribute files, edit policies and create environments and builds. Confirm Azure Pipelines hosted agent capacity before running the starter build.
* The initial Azure CLI user needs permission to create a resource group, deploy storage, assign the container role and read their own Entra object ID. Use temporary elevated access for this step. The Bicep template assigns Storage Blob Data Contributor to the signed-in user at container scope.
* Use a fixed external IPv4 address permitted by your network team. The example allows one address through the storage firewall. It does not create a private endpoint. Use private networking and a connected runner if required by policy. The state store incurs charges.
* The example uses a short-lived Azure DevOps personal access token. Restrict it to the target organisation and necessary project, code, build and environment management scopes. Use a protected shell. Never enter a token as a command argument or paste it into Git. If tokens are prohibited, adapt the provider authentication before using this example.

## 2. Create the state store

Replace the placeholders before running. Use lowercase slugs from 3 to 40 characters. Keep the identifiers stable for all later runs.

```bash
az login
export SUBSCRIPTION_ID='<lowercase-subscription-guid>'
az account set --subscription "$SUBSCRIPTION_ID"
az account show --query '{subscription:name,tenant:tenantId}'
export ORG=example-org
export PROJECT=sample-service
export RUNNER_IP='<approved-public-ipv4>'
bash launch.sh preview
bash launch.sh bootstrap
```

The first command that creates resources is bootstrap. It checks the subscription, creates the dedicated group, deploys [state.bicep](state.bicep) and checks container access for up to three minutes. It never invokes Terraform. Repeating it with the same inputs targets the same resources. It replaces the IP allowlist. Running it as another operator grants another assignment without revoking the original one. Review previous assignments during handover.

## 3. Configure and apply

The defaults work without a variable file. To change them, set these optional variables before planning and preserve the configuration privately for later runs.

```bash
export TF_VAR_repositories='["infrastructure","application","pipeline-templates"]'
export TF_VAR_environments='["dev","test","prod"]'
export TF_VAR_reviewers=1
read -rsp 'Azure DevOps token: ' AZDO_PERSONAL_ACCESS_TOKEN
echo
export AZDO_PERSONAL_ACCESS_TOKEN
bash launch.sh plan
bash launch.sh apply
bash launch.sh verify
unset AZDO_PERSONAL_ACCESS_TOKEN
```

Apply creates a fresh plan. Inspect that exact plan for the correct organisation, project, repositories and policy changes. Type the requested organisation/project pair to proceed. The script removes the temporary plan on exit. Retain the generated Terraform lock file in your private deployment repository. Keep state access separate from the teams deploying applications.

## 4. Demonstrate the result

1. Open the project URL printed by Terraform. Confirm private visibility, the Agile board and the three environments.
2. In Repos select infrastructure. Check main contains START-HERE.md and azure-pipelines.yml. The automatically created project-named repository is outside the module. Review or restrict it separately.
3. Under Pipelines queue check-infrastructure against main. Authorise the project build identity to read that repository if requested. Expect the starter file checks and commit lookup to pass.
4. Create a feature branch, change START-HERE.md and submit a pull request. Confirm the author cannot satisfy the required independent vote. Check bypass permissions separately. This policy does not grant individual user access.
5. Confirm the blob exists at `tfstate/example-org/sample-service/platform/azuredevops-project.tfstate` for the example names. Verify returns zero for a clean plan, two for pending changes and one for an error. Resolve drift before handing over.

## 5. Recover and retire

| Symptom | Action |
|---|---|
| Backend 403 | Verify the user, source IP, network path and container role. Allow time for propagation. Retry the same bootstrap with the original identity if required. |
| Project already exists | Stop. Check state identifiers and subscription. Import pre-existing resources only after reviewing ownership. Never create a second state to bypass an error. |
| Repository seed fails | Verify the initial branch is main, the repository is initialised and the operator can contribute before policies apply. Inspect existing commits before a retry. |
| Interrupted apply | Preserve the backend. Confirm no writer is active, review the next plan and import resources missing from state before continuing. |
| No independent reviewer | Add an authorised teammate before the first PR. A solo operator cannot approve their own change. |

The project and managed repositories include lifecycle deletion guards. No automatic destroy command is provided. For authorised retirement, export code and history, preserve audit evidence, review dependencies, then remove guards in a private reviewed change and inspect a destroy plan against the original backend. Retain state backups as required. The Bicep group has a separate lifecycle. Delete it only after confirming no resources or state are still in use.

## References

[AzureRM state backend](https://developer.hashicorp.com/terraform/language/backend/azurerm) · [Azure DevOps provider](https://registry.terraform.io/providers/microsoft/azuredevops/latest/docs) · [Azure Storage firewall](https://learn.microsoft.com/azure/storage/common/storage-network-security) · [Azure Repos policies](https://learn.microsoft.com/azure/devops/repos/git/branch-policies)

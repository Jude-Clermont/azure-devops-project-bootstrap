#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
action=${1:-preview}
case "$action" in preview|bootstrap|plan|apply|verify) ;; *) echo "Use preview, bootstrap, plan, apply or verify" >&2; exit 2;; esac
: "${ORG:?Azure DevOps organisation slug}" "${PROJECT:?Project slug}" "${SUBSCRIPTION_ID:?Azure subscription ID}"
for slug in "$ORG" "$PROJECT"; do
  [[ $slug =~ ^[a-z][a-z0-9-]{1,38}[a-z0-9]$ ]] || { echo 'Use 3-40 lowercase letters, digits or internal hyphens' >&2; exit 2; }
done
[[ $SUBSCRIPTION_ID =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]] || exit 2
hash=$(printf '%s' "$SUBSCRIPTION_ID/$ORG/$PROJECT" | sha256sum | cut -c1-18)
group="rg-ado-$PROJECT-$hash"
account="stado$hash"
key="$ORG/$PROJECT/platform/azuredevops-project.tfstate"
echo "Subscription $SUBSCRIPTION_ID | $group | $account | tfstate/$key"
if [[ $action == preview ]]; then exit 0; fi
[[ $(az account show --query id -o tsv) == "$SUBSCRIPTION_ID" ]] || { echo 'Wrong Azure subscription' >&2; exit 1; }
export ARM_SUBSCRIPTION_ID="$SUBSCRIPTION_ID"
if [[ $action == bootstrap ]]; then
  : "${RUNNER_IP:?Set the fixed public IPv4 address of your workstation}"
  python3 -c 'import ipaddress,sys; ip=ipaddress.IPv4Address(sys.argv[1]); sys.exit(0 if ip.is_global and not ip.is_multicast else 2)' "$RUNNER_IP"
  user=$(az ad signed-in-user show --query id -o tsv)
  exists=$(az group exists -n "$group" -o tsv)
  if [[ $exists == false ]]; then
    az group create -n "$group" -l uksouth --tags Bootstrap="$hash" -o none
  else
    [[ $(az group show -n "$group" --query tags.Bootstrap -o tsv) == "$hash" ]] || { echo 'Unrecognised group. Stopping.' >&2; exit 1; }
  fi
  az deployment group create -g "$group" -n state-store --template-file state.bicep \
    --parameters accountName="$account" operatorId="$user" runnerIp="$RUNNER_IP" -o none
fi
ready=false
for attempt in {1..18}; do
  if [[ $(az storage container exists --account-name "$account" -n tfstate --auth-mode login --query exists -o tsv 2>/dev/null) == true ]]; then
    ready=true
    break
  fi
  if [[ $action != bootstrap ]]; then break; fi
  sleep 10
done
if [[ $ready != true ]]; then echo 'State unavailable. Check IP, RBAC propagation and bootstrap.' >&2; exit 1; fi
if [[ $action == bootstrap ]]; then echo 'State storage ready'; exit 0; fi
: "${AZDO_PERSONAL_ACCESS_TOKEN:?Supply a short-lived token through the environment}"
export TF_DATA_DIR="$PWD/.terraform/$hash" TF_WORKSPACE=default
export TF_VAR_project_name="$PROJECT" TF_VAR_organisation="$ORG"
export AZDO_ORG_SERVICE_URL="https://dev.azure.com/$ORG"
terraform init -input=false -reconfigure -backend-config="storage_account_name=$account" \
  -backend-config=container_name=tfstate -backend-config="key=$key" \
  -backend-config=use_azuread_auth=true -backend-config=use_cli=true
terraform validate
if [[ $action == verify ]]; then
  terraform output
  terraform plan -input=false -detailed-exitcode -lock-timeout=2m
  exit 0
fi
plan=$(mktemp "$TF_DATA_DIR/run.XXXXXXXX")
trap 'rm -f "$plan"' EXIT
terraform plan -input=false -lock-timeout=2m -out="$plan"
if [[ $action == apply ]]; then
  read -r -p "Type $ORG/$PROJECT to apply this plan: " confirm
  [[ $confirm == "$ORG/$PROJECT" ]] || exit 3
  terraform apply -lock-timeout=2m "$plan"
fi

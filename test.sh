#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
bash -n launch.sh
export ORG=example-org PROJECT=sample-service
export SUBSCRIPTION_ID=00000000-0000-0000-0000-000000000000
first=$(bash launch.sh preview)
[[ "$first" == *"tfstate/example-org/sample-service/platform/azuredevops-project.tfstate" ]]
[[ "$first" == "$(bash launch.sh preview)" ]]
[[ "$first" != "$(PROJECT=second-service bash launch.sh preview)" ]]
if PROJECT='../escape' bash launch.sh preview; then exit 1; fi
# Simulate a successful first run with no cloud access or credentials.
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
export TRACE="$temp/events"
cat >"$temp/az" <<'STUB'
#!/usr/bin/env bash
echo "$1 $2" >> "$TRACE"
case "$1 $2" in
 "account show") echo "$SUBSCRIPTION_ID" ;;
 "ad signed-in-user") echo "mock-user" ;;
 "group exists") echo false ;;
 "group create"|"deployment group") ;;
 "storage container") echo true ;;
 *) exit 9 ;;
esac
STUB
cat >"$temp/terraform" <<'STUB'
#!/usr/bin/env bash
echo "$1" >> "$TRACE"
exit 10
STUB
chmod +x "$temp/az" "$temp/terraform"
PATH="$temp:$PATH" RUNNER_IP=8.8.8.8 bash launch.sh bootstrap
diff -u <(printf '%s\n' 'account show' 'ad signed-in-user' 'group exists' 'group create' 'deployment group' 'storage container') "$TRACE"
echo 'Bootstrap sequence and project isolation passed'

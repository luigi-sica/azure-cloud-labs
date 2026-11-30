```bash
# Variables
SUBSCRIPTION_ID="<SUBSCRIPTION_ID>"
TENANT_DOMAIN="<TENANT_DOMAIN>.onmicrosoft.com"
RG_NAME="rg-lab-iam"
LOCATION="italynorth"
ROLE_NAME="NetOps Restricted Operator"
TEST_USER_UPN="netops-user-test@$TENANT_DOMAIN"
TEMP_PASSWORD="<TEMP_PASSWORD>"
VNET_NAME="vnet-lab-cli"
SCOPE="/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RG_NAME"

# 1. Provisioning (Admin)
az login --tenant "$TENANT_DOMAIN"
az account set --subscription "$SUBSCRIPTION_ID"

az group create --name "$RG_NAME" --location "$LOCATION"

az ad user create \
  --display-name "NetOps Test User" \
  --user-principal-name "$TEST_USER_UPN" \
  --mail-nickname "netops-user-test" \
  --password "$TEMP_PASSWORD"

az role definition create --role-definition netops-custom-role.json

# MSYS_NO_PATHCONV=1 prevents Git Bash on Windows from rewriting the /subscriptions/... path
MSYS_NO_PATHCONV=1 az role assignment create \
  --assignee "$TEST_USER_UPN" \
  --role "$ROLE_NAME" \
  --scope "$SCOPE"

# 2. Verification & Guardrail Testing (Test User)
az login -u "$TEST_USER_UPN" -p "$TEMP_PASSWORD"

# Allowed: Create VNet inside rg-lab-iam
az network vnet create \
  --resource-group "$RG_NAME" \
  --name "$VNET_NAME" \
  --address-prefix 10.10.0.0/16 \
  --subnet-name default \
  --subnet-prefix 10.10.1.0/24

# Blocked by NotActions: Expected AuthorizationFailed error
az network vnet delete \
  --resource-group "$RG_NAME" \
  --name "$VNET_NAME"

# 3. Cleanup (Admin)
az login --tenant "$TENANT_DOMAIN"
az group delete --name "$RG_NAME" --yes --no-wait
az ad user delete --id "$TEST_USER_UPN"
az role definition delete --name "$ROLE_NAME"
```
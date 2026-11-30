# Troubleshooting — Lab 02

## 1. Deployment Blocked in West Europe
- **Issue:** `terraform apply` failed with `403 RequestDisallowedByAzure` due to regional provisioning restrictions.
- **Fix:** Changed `location` to `"Italy North"` in `main.tf` and re-ran `terraform apply`.

## 2. Resource Group Deletion Blocked by Private DNS Zone
- **Issue:** Resource Group deletion failed because the Private DNS Zone (`privatelink.blob.core.windows.net`) was still present in the Resource Group.
- **Fix:** Deleted the Private DNS Zone manually via Azure CLI, then re-ran `terraform apply` to reconcile the Terraform state and recreate the resources cleanly in `Italy North`:
  ```bash
  az network private-dns zone delete -g rg-tf-hub-spoke-lab -n privatelink.blob.core.windows.net -y
  terraform apply -auto-approve
  ```

## 3. Private Endpoint IP Returned `None`
- **Issue:** `az network private-endpoint list` returned `None` when querying `customDnsConfigs`.
- **Fix:** Queried the Private Endpoint NIC directly to retrieve the private IP address (`10.20.1.4`):
  ```bash
  az network nic list -g rg-tf-hub-spoke-lab --query "[].{NIC:name, PrivateIP:ipConfigurations[0].privateIPAddress}" -o tsv
  ```
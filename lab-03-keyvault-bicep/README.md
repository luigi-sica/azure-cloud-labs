# Lab 03: Azure Key Vault with Bicep, RBAC & Soft-Delete

## Overview
This lab provisions an **Azure Key Vault** using Bicep, secures secret access with **Azure RBAC** instead of legacy Vault Access Policies, and validates the **Soft-Delete** and recovery lifecycle via Azure PowerShell.

## Key Design Choices
* **Parameter & Sensitive Input Separation (`main.bicep` vs. `main.bicepparam`):** Environment-specific and sensitive configuration values (such as tenant/environment parameters) are isolated in `main.bicepparam` so `main.bicep` stays reusable and free of hardcoded data. Actual secret values are never stored in IaC files—they are injected directly at the Data Plane via PowerShell (`SecureString`).
* **Control Plane vs. Data Plane:** Resource Group creation and Key Vault provisioning go through ARM (`management.azure.com`), while secret CRUD and recovery hit the vault's Data Plane endpoint (`https://<vault-name>.vault.azure.net`).
* **RBAC & Least Privilege:** Configured with `enableRbacAuthorization: true`. Deploying the vault does not grant access to its secrets; `Key Vault Secrets Officer` was assigned explicitly at the vault scope to test full secret lifecycle operations. In production, read-only applications or Managed Identities should use `Key Vault Secrets User`.
* **Soft-Delete vs. Purge Protection:** Soft-Delete is enabled with a 7-day retention window (`softDeleteRetentionInDays: 7`) to allow recovery of deleted secrets. `enablePurgeProtection` is intentionally omitted so the vault can be purged at lab teardown (in production, both should be enabled to block permanent deletion during retention).

## Prerequisites
* Azure subscription with the `Az` PowerShell module
* Bicep CLI installed manually in the system `PATH` (required by Azure PowerShell)

## Folder Structure
```text
lab-03-keyvault-bicep/
├── main.bicep                                  # Reusable Key Vault definition and outputs
├── main.bicepparam                             # Separated environment & sensitive parameters
├── assets/
│   └── keyvault-dataplane-softdelete.png       # Data Plane & Soft-Delete recovery verification
├── TROUBLESHOOTING.md                          # Deployment issues and fixes
└── README.md
```

## Deployment & Verification

### 1. Create Resource Group & Deploy Key Vault (Control Plane)
```powershell
New-AzResourceGroup -Name "rg-bicep-keyvault-lab" -Location "italynorth"

$deployment = New-AzResourceGroupDeployment `
  -ResourceGroupName "rg-bicep-keyvault-lab" `
  -TemplateFile ".\main.bicep" `
  -TemplateParameterFile ".\main.bicepparam"
```

### 2. Assign Data Plane RBAC Role
```powershell
New-AzRoleAssignment `
  -ObjectId (Get-AzADUser -SignedIn).Id `
  -RoleDefinitionName "Key Vault Secrets Officer" `
  -Scope $deployment.Outputs.keyVaultId.Value

# Note: Allow 30–60 seconds for RBAC Data Plane permissions to propagate before running secret commands.
```

### 3. Secret Management & Soft-Delete Recovery (Data Plane)
```powershell
# Create and read a test secret (dummy value used for lab purposes)
Set-AzKeyVaultSecret -VaultName $deployment.Outputs.keyVaultName.Value -Name "AppDbPassword" -SecretValue (ConvertTo-SecureString "P@ssw0rd-Sicura-Lab03!" -AsPlainText -Force)
Get-AzKeyVaultSecret -VaultName $deployment.Outputs.keyVaultName.Value -Name "AppDbPassword" -AsPlainText

# Soft-delete, inspect removed state, and recover
Remove-AzKeyVaultSecret -VaultName $deployment.Outputs.keyVaultName.Value -Name "AppDbPassword" -Force
Get-AzKeyVaultSecret -VaultName $deployment.Outputs.keyVaultName.Value -InRemovedState
Undo-AzKeyVaultSecretRemoval -VaultName $deployment.Outputs.keyVaultName.Value -Name "AppDbPassword"
```

### Verification Output
![Key Vault Data Plane and Soft-Delete Verification](./assets/keyvault-dataplane-softdelete.png)

### 4. Cleanup
Deleting the Resource Group leaves the Key Vault in a soft-deleted state for 7 days. Once the vault is soft-deleted (and because Purge Protection is disabled), run an explicit purge to completely clean up the subscription:
```powershell
Remove-AzResourceGroup -Name "rg-bicep-keyvault-lab" -Force
Remove-AzKeyVault -VaultName $deployment.Outputs.keyVaultName.Value -InRemovedState -Location "italynorth" -Force
```

## Troubleshooting
See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) for deployment issues, Key Vault API constraints, and cleanup notes.
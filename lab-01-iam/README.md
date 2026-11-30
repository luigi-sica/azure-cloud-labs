# Lab 01: Azure IAM and Least-Privilege RBAC Governance

## Overview
This project shows how to apply the Principle of Least Privilege in Microsoft Azure using a Custom RBAC Role scoped to a dedicated Resource Group (`rg-lab-iam`). The goal is to let a network operator deploy and manage virtual networks while blocking destructive deletion actions across the Azure Portal, Azure CLI, and Azure PowerShell.

## Architecture and Components
- **Scope:** Resource Group `rg-lab-iam` (Region: `italynorth`)
- **Custom Role:** `NetOps Restricted Operator`
- **Test Identity:** `netops-user-test` (Microsoft Entra ID user with MFA enforced via Security Defaults)
- **Target Resources:** Virtual Networks (`vnet-lab-iam`, `vnet-lab-cli`, `vnet-lab-ps`)

## Custom Role Permissions (`netops-custom-role.json`)
**Allowed (`Actions`):**
- `*/read`: Read access to resources inside the scope.
- `Microsoft.Network/*`: Full management of networking resources.
- `Microsoft.Resources/deployments/*`: Permission to validate, run, and manage ARM deployments started from the Azure Portal or templates.

**Blocked (`NotActions`):**
- `Microsoft.Network/virtualNetworks/delete`: Blocks deletion of Virtual Networks.
- `Microsoft.Network/virtualNetworks/virtualNetworkPeerings/delete`: Blocks deletion of VNet peerings.

## Design Decisions: Deployment Permissions
1. **Wildcard vs. Granular Deployment Permissions**
   In this lab, I granted `Microsoft.Resources/deployments/*` instead of listing the three individual actions (`read`, `write`, and `validate/action`). This keeps the role definition short and makes it easy to clean up test deployment records. In production, granting only `read`, `write`, and `validate/action` is safer because leaving out `deployments/delete` prevents operators from deleting deployment audit history.

2. **Azure Portal vs. CLI and PowerShell**
   Creating resources through the Azure Portal, Bicep, or ARM templates goes through the `Microsoft.Resources/deployments` engine to validate and run templates before calling resource providers. Azure CLI (`az network vnet create`), PowerShell (`New-AzVirtualNetwork`), and Terraform interact directly with the `Microsoft.Network` resource provider APIs instead. Because they don't rely on ARM deployments the same way the Portal does, deployment permissions aren't required.

## Validation and Testing
1. **Azure Portal Validation:**
   - **Positive Test:** Signed in as `netops-user-test` and created `vnet-lab-iam` inside `rg-lab-iam`.
   - **Negative Test:** Tried to delete `vnet-lab-iam` from the Portal; blocked with an `AuthorizationFailed` error enforced by `NotActions`.

2. **Azure CLI Automation (`lab-iam.sh`):**
   - **Provisioning from Scratch:** Rebuilt `rg-lab-iam`, `netops-user-test`, and the Custom Role directly from `netops-custom-role.json` using `az role definition create`.
   - **Positive Test:** Deployed `vnet-lab-cli` (`az network vnet create`) after RBAC propagation (~60 seconds).
   - **Negative Test:** Tried to delete the VNet via CLI (`az network vnet delete`); blocked with `AuthorizationFailed`.

3. **Azure PowerShell Validation (`lab-iam.ps1`):**
   - **Role Definition Workaround:** Because `Az.Resources` ignored flat `-InputFile` JSONs and top-level `Actions` arrays, I cloned the built-in `Reader` role (`Get-AzRoleDefinition "Reader"`) and populated the nested `.Permissions[0].Actions` and `.Permissions[0].NotActions` lists directly before running `New-AzRoleDefinition`.
   - **Token Refresh & Positive Test:** After waiting for RBAC propagation and clearing the cached session (`Clear-AzContext -Force`) to get a fresh token for `netops-user-test`, deployed `vnet-lab-ps` with `New-AzVirtualNetwork`.
   - **Negative Test:** Tried to remove the VNet via `Remove-AzVirtualNetwork -Force`; blocked with `403 Forbidden (AuthorizationFailed)` on `Microsoft.Network/virtualNetworks/delete`.

## Repository Structure
- `README.md`: Project overview, architecture, validation results, and design notes.
- `netops-custom-role.json`: Sanitized Custom RBAC role definition used for CLI deployment.
- `lab-iam.sh`: Automated provisioning, RBAC test, and cleanup script using Azure CLI.
- `lab-iam.ps1`: End-to-end PowerShell script using `.Permissions[0]` manipulation, RBAC testing, and cleanup.
- `TROUBLESHOOTING.md`: Real errors and `AuthorizationFailed` logs captured during Portal, CLI, and PowerShell testing.
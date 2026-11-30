# Troubleshooting Log — Lab 01 (Custom RBAC)

### 1. Portal Deployment Blocked Before Adding `Microsoft.Resources/deployments/*`
- **Error:** `AuthorizationFailed` on `Microsoft.Resources/deployments/validate/action` and `Microsoft.Resources/deployments/write` when creating `vnet-lab-iam` from the Azure Portal.
- **Root Cause:** Granting `Microsoft.Network/*` alone allows direct API calls (CLI/PowerShell), whereas the Azure Portal orchestrates resource creation through Azure Resource Manager deployments.
- **Resolution:** Added `Microsoft.Resources/deployments/*` to the `Actions` array in `netops-custom-role.json`.

### 2. `InvalidActionOrNotAction` on Virtual Network Peerings
- **Error:** `'Microsoft.Network/virtualNetworkPeerings/delete' does not match any of the actions supported by the providers.`
- **Root Cause:** In Azure Resource Manager, VNet peerings are a child resource under `virtualNetworks`, not a top-level resource type under `Microsoft.Network`.
- **Resolution:** Updated the `NotActions` entry to `Microsoft.Network/virtualNetworks/virtualNetworkPeerings/delete`.

### 3. `MissingSubscription` When Passing `--scope` in Git Bash on Windows
- **Error:** `The request did not have a subscription or a valid tenant level resource provider.`
- **Root Cause:** MSYS2/Git Bash automatically converts POSIX-style arguments starting with `/` (such as `/subscriptions/...`) into local Windows paths (`C:/Program Files/Git/subscriptions/...`).
- **Resolution:** Exported `MSYS_NO_PATHCONV=1` before running Azure CLI commands containing ARM resource IDs.

### 4. Entra ID Test User Rejected by Personal Microsoft Account Login Prompt
- **Error:** `That Microsoft account doesn't exist. Enter a different account or get a new one.`
- **Root Cause:** Windows Web Account Manager (WAM) defaulted to consumer Microsoft Account authentication instead of the target Entra ID directory.
- **Resolution:** Authenticated explicitly with `az login --tenant <TENANT_DOMAIN>.onmicrosoft.com` and selected **Work or school account** in the sign-in dialog.

### 5. PowerShell `New-AzRoleDefinition` Serialization Bug (`-InputFile` & Top-Level `Actions`)
- **Error:** `New-AzRoleDefinition -InputFile .\netops-custom-role.json` fails with `Invalid value for Permissions` (`400 Bad Request`). Cloning `Reader` (`$Role = Get-AzRoleDefinition "Reader"`) and modifying top-level `$Role.Actions` succeeds without error, but saves only `*/read`, causing `New-AzVirtualNetwork` to fail with `403 AuthorizationFailed` on `Microsoft.Network/virtualNetworks/write`. Exporting the role JSON directly from the Azure Portal also fails due to the nested `properties` wrapper and hardcoded role GUID.
- **Root Cause:** Recent versions of the `Az.Resources` PowerShell module serialize the nested `$Role.Permissions[0]` object into the ARM REST payload (`properties.permissions[0]`) and ignore flat `-InputFile` definitions or top-level `$Role.Actions` arrays.
- **Resolution:** Populated `$Role.Permissions[0].Actions` and `$Role.Permissions[0].NotActions` explicitly in memory before creating or updating the role:
  ```powershell
  $Role = Get-AzRoleDefinition "Reader"
  $Role.Id = $null
  $Role.Name = "NetOps Restricted Operator"
  $Role.Description = "Manages network resources without permission to delete VNets or virtual network peerings"
  $Role.IsCustom = $true

  $Role.Permissions[0].Actions.Clear()
  @("*/read", "Microsoft.Network/*", "Microsoft.Resources/deployments/*") | ForEach-Object {
      $Role.Permissions[0].Actions.Add($_)
  }

  $Role.Permissions[0].NotActions.Clear()
  @("Microsoft.Network/virtualNetworks/delete", "Microsoft.Network/virtualNetworks/virtualNetworkPeerings/delete") | ForEach-Object {
      $Role.Permissions[0].NotActions.Add($_)
  }

  $Role.AssignableScopes.Clear()
  $Role.AssignableScopes.Add("/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-lab-iam")

  New-AzRoleDefinition -Role $Role
  ```

### 6. Microsoft Graph Token Failure & Multi-Line Paste Breaks in VS Code PowerShell
- **Error:** `Authentication failed against resource MicrosoftGraphEndpointResourceId` when running Entra ID cmdlets (`New-AzADUser` / `Get-AzADUser`), or broken multi-line pastes triggering PSReadLine `>>` prompts in the VS Code integrated terminal.
- **Root Cause:** Azure PowerShell separates ARM (`management.azure.com`) and Microsoft Graph (`graph.microsoft.com`) token audiences; switching tenants or accounts without `-Tenant` leaves stale Graph tokens in cache. Additionally, PSReadLine treats blank lines inside interactive pastes as premature command terminators.
- **Resolution:** Passed `-Tenant "<TENANT_DOMAIN>.onmicrosoft.com"` explicitly to `Connect-AzAccount`, cleared cached sessions with `Clear-AzContext -Force` when switching accounts, and executed commands without blank lines.

### 7. Cached `403 AuthorizationFailed` During RBAC Control-Plane Propagation
- **Error:** Running `New-AzVirtualNetwork` immediately after role creation or update returned `403 Forbidden (AuthorizationFailed)` on `Microsoft.Network/virtualNetworks/write`, even though `Get-AzRoleAssignment` confirmed the assignment was active.
- **Root Cause:** Regional ARM endpoints (`italynorth`) require 1–5 minutes to propagate custom role permission changes, and cached local ARM tokens issued prior to propagation do not reflect updated permissions.
- **Resolution:** Verified persisted permissions via `(Get-AzRoleDefinition -Name "NetOps Restricted Operator" -Scope "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-lab-iam").Permissions`, waited ~60 seconds, flushed the cached token (`Disconnect-AzAccount; Clear-AzContext -Force`), and re-authenticated as `netops-user-test`.

### 8. Expected RBAC Enforcement Verification (`AuthorizationFailed`)
- **Validation Output (Azure CLI & PowerShell):** Attempting to delete `vnet-lab-cli` (`az network vnet delete`) or `vnet-lab-ps` (`Remove-AzVirtualNetwork -Force`) as `netops-user-test` confirmed that `NotActions` overrides `Microsoft.Network/*`:
  ```text
  (AuthorizationFailed) The client 'netops-user-test@<TENANT_DOMAIN>.onmicrosoft.com' with object id '<USER_OBJECT_ID>' does not have authorization to perform action 'Microsoft.Network/virtualNetworks/delete' over scope '/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-lab-iam/providers/Microsoft.Network/virtualNetworks/vnet-lab-cli' or the scope is invalid.
  
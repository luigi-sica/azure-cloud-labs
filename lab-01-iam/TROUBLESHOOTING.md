# Troubleshooting Log — Lab 01 (Custom RBAC)

### 1. Portal deployment blocked (`AuthorizationFailed`)
- **Issue:** Creating `vnet-lab-iam` from the Azure Portal failed with `AuthorizationFailed` on `Microsoft.Resources/deployments/validate/action` and `write`, even though `Microsoft.Network/*` was granted.
- **Fix:** Added `Microsoft.Resources/deployments/*` to `Actions` in `netops-custom-role.json`. Direct CLI/PowerShell calls work with `Microsoft.Network/*` alone, but the Azure Portal creates resources through ARM deployments.

### 2. `InvalidActionOrNotAction` on VNet peerings
- **Issue:** Role creation failed because `Microsoft.Network/virtualNetworkPeerings/delete` wasn't recognized as a valid provider action.
- **Fix:** Updated the `NotActions` entry to `Microsoft.Network/virtualNetworks/virtualNetworkPeerings/delete`, since VNet peerings are a child resource under `virtualNetworks`.

### 3. `MissingSubscription` when using `--scope` in Git Bash
- **Issue:** Azure CLI commands with `--scope /subscriptions/...` failed with `The request did not have a subscription or a valid tenant level resource provider.`
- **Fix:** Ran `export MSYS_NO_PATHCONV=1` before executing the commands, stopping Git Bash (MSYS2) on Windows from converting leading `/` resource IDs into local paths like `C:/Program Files/Git/subscriptions/...`.

### 4. Entra ID test user rejected by personal Microsoft login
- **Issue:** Signing in with the test user returned `That Microsoft account doesn't exist` because Windows Web Account Manager defaulted to personal Microsoft accounts.
- **Fix:** Logged in explicitly with `az login --tenant <TENANT_DOMAIN>.onmicrosoft.com` and selected **Work or school account** in the prompt.

### 5. PowerShell `New-AzRoleDefinition` serialization bug
- **Issue:** `New-AzRoleDefinition -InputFile .\netops-custom-role.json` failed with `400 Bad Request` (`Invalid value for Permissions`). Cloning `Reader` and editing top-level `$Role.Actions` succeeded without errors, but only saved `*/read` (causing `403 AuthorizationFailed` on `New-AzVirtualNetwork`). Portal-exported JSON also failed due to its nested `properties` wrapper and hardcoded GUID.
- **Fix:** Recent versions of `Az.Resources` serialize the nested `$Role.Permissions[0]` object and ignore flat `-InputFile` or top-level `$Role.Actions` changes. Populated `$Role.Permissions[0].Actions` and `NotActions` directly in memory before creating the role:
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

### 6. Microsoft Graph token failure & broken multi-line pastes in VS Code
- **Issue:** Entra ID cmdlets (`New-AzADUser` / `Get-AzADUser`) failed with `Authentication failed against resource MicrosoftGraphEndpointResourceId`, and pasting multi-line blocks with blank lines in the VS Code terminal broke into `>>` prompts.
- **Fix:** Passed `-Tenant "<TENANT_DOMAIN>.onmicrosoft.com"` to `Connect-AzAccount` and ran `Clear-AzContext -Force` when switching accounts to clear stale Graph tokens. Removed blank lines before pasting interactive commands in PSReadLine.

### 7. Cached `403 AuthorizationFailed` right after updating the role
- **Issue:** Running `New-AzVirtualNetwork` immediately after updating the custom role still returned `403 AuthorizationFailed`, even though `Get-AzRoleAssignment` showed the role assigned.
- **Fix:** Confirmed the updated permissions with `(Get-AzRoleDefinition -Name "NetOps Restricted Operator" -Scope "/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-lab-iam").Permissions`, waited ~60 seconds for ARM propagation in `italynorth`, cleared the cached token (`Disconnect-AzAccount; Clear-AzContext -Force`), and logged back in as `netops-user-test`.

---

### Expected Behavior — RBAC Enforcement Verification
Attempting to delete `vnet-lab-cli` (`az network vnet delete`) or `vnet-lab-ps` (`Remove-AzVirtualNetwork -Force`) as `netops-user-test` returned the expected `AuthorizationFailed` error, confirming that `NotActions` overrides `Microsoft.Network/*`:

```text
(AuthorizationFailed) The client 'netops-user-test@<TENANT_DOMAIN>.onmicrosoft.com' with object id '<USER_OBJECT_ID>' does not have authorization to perform action 'Microsoft.Network/virtualNetworks/delete' over scope '/subscriptions/<SUBSCRIPTION_ID>/resourceGroups/rg-lab-iam/providers/Microsoft.Network/virtualNetworks/vnet-lab-cli' or the scope is invalid.
```

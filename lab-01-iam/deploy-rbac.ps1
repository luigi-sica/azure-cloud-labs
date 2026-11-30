```powershell
# Variables
$SubscriptionId = "<SUBSCRIPTION_ID>"
$TenantDomain   = "<TENANT_DOMAIN>.onmicrosoft.com"
$RgName         = "rg-lab-iam"
$Location       = "italynorth"
$RoleName       = "NetOps Restricted Operator"
$TestUserUpn    = "netops-user-test@$TenantDomain"
$TempPassword   = "<TEMP_PASSWORD>"
$VnetName       = "vnet-lab-ps"
$Scope          = "/subscriptions/$SubscriptionId/resourceGroups/$RgName"

# 1. Provisioning (Admin)
Connect-AzAccount -Tenant $TenantDomain
Set-AzContext -SubscriptionId $SubscriptionId

New-AzResourceGroup -Name $RgName -Location $Location

$SecurePassword = ConvertTo-SecureString -String $TempPassword -AsPlainText -Force
$TestUser = New-AzADUser -DisplayName "NetOps Test User" -UserPrincipalName $TestUserUpn -MailNickname "netops-user-test" -Password $SecurePassword -AccountEnabled $true

# Clone Reader and mutate nested Permissions[0] (Az.Resources workaround)
$Role = Get-AzRoleDefinition "Reader"
$Role.Id = $null
$Role.Name = $RoleName
$Role.Description = "Manages network resources without permission to delete VNets or virtual network peerings"
$Role.IsCustom = $true

$Role.Permissions[0].Actions.Clear()
@("*/read", "Microsoft.Network/*", "Microsoft.Resources/deployments/*") | ForEach-Object { $Role.Permissions[0].Actions.Add($_) }

$Role.Permissions[0].NotActions.Clear()
@("Microsoft.Network/virtualNetworks/delete", "Microsoft.Network/virtualNetworks/virtualNetworkPeerings/delete") | ForEach-Object { $Role.Permissions[0].NotActions.Add($_) }

$Role.AssignableScopes.Clear()
$Role.AssignableScopes.Add($Scope)

New-AzRoleDefinition -Role $Role

Start-Sleep -Seconds 30
New-AzRoleAssignment -ObjectId $TestUser.Id -RoleDefinitionName $RoleName -Scope $Scope

# 2. RBAC Validation (Test User)
Start-Sleep -Seconds 60
Disconnect-AzAccount
Clear-AzContext -Force
Connect-AzAccount -Tenant $TenantDomain

New-AzVirtualNetwork -ResourceGroupName $RgName -Name $VnetName -Location $Location -AddressPrefix "10.2.0.0/16" # Expected: Succeeded
Remove-AzVirtualNetwork -ResourceGroupName $RgName -Name $VnetName -Force # Expected: 403 AuthorizationFailed

# 3. Cleanup (Admin)
Disconnect-AzAccount
Clear-AzContext -Force
Connect-AzAccount -Tenant $TenantDomain
Set-AzContext -SubscriptionId $SubscriptionId

Remove-AzRoleAssignment -ObjectId $TestUser.Id -RoleDefinitionName $RoleName -Scope $Scope
Get-AzRoleDefinition -Name $RoleName -Scope $Scope | Remove-AzRoleDefinition -Force
Remove-AzADUser -UserPrincipalName $TestUserUpn
Remove-AzResourceGroup -Name $RgName -Force
```
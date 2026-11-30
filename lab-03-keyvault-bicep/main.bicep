targetScope = 'resourceGroup'

@description('Azure region for the Key Vault deployment')
param location string = resourceGroup().location

@description('Prefix for the globally unique Key Vault name')
@minLength(3)
@maxLength(10)
param vaultNamePrefix string = 'kv-az104'

@description('Environment tag')
param environment string = 'lab'

var keyVaultName = take('${vaultNamePrefix}-${uniqueString(resourceGroup().id)}', 24)

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  tags: {
    environment: environment
    project: 'azure-cloud-labs'
    managedBy: 'bicep'
  }
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
    publicNetworkAccess: 'Enabled'
  }
}

output keyVaultName string = keyVault.name
output keyVaultUri string = keyVault.properties.vaultUri
output keyVaultId string = keyVault.id

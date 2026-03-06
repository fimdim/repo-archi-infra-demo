@description('The name of the user-assigned managed identity')
param name string

@description('The Azure region where the managed identity will be deployed')
param location string

@description('Resource tags for the managed identity')
param tags object = {}

resource managedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' = {
  name: name
  location: location
  tags: tags
}

@description('The resource ID of the user-assigned managed identity')
output id string = managedIdentity.id

@description('The name of the user-assigned managed identity')
output name string = managedIdentity.name

@description('The principal ID of the managed identity')
output principalId string = managedIdentity.properties.principalId

@description('The client ID of the managed identity')
output clientId string = managedIdentity.properties.clientId

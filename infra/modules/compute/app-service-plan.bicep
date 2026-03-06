// Parameters
@description('Name of the App Service Plan')
param name string

@description('Azure region for deployment')
param location string

@description('SKU name (e.g., B1, S1, P1v3)')
param skuName string = 'B1'

@description('SKU tier (e.g., Basic, Standard, Premium)')
param skuTier string = 'Basic'

@description('OS kind: linux or app (Windows)')
@allowed([
  'linux'
  'app'
])
param kind string = 'linux'

@description('Set to true for Linux App Service Plan')
param reserved bool = true

@description('Resource tags')
param tags object = {}

// App Service Plan resource
resource appServicePlan 'Microsoft.Web/serverfarms@2024-11-01' = {
  name: name
  location: location
  kind: kind
  tags: tags
  sku: {
    name: skuName
    tier: skuTier
  }
  properties: {
    reserved: reserved
  }
}

// Outputs
@description('Resource ID of the App Service Plan')
output id string = appServicePlan.id

@description('Name of the App Service Plan')
output name string = appServicePlan.name

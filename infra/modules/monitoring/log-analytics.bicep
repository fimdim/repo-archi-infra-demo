@description('The name of the Log Analytics workspace')
@minLength(4)
@maxLength(63)
param name string

@description('The location/region where the Log Analytics workspace will be deployed')
param location string

@description('The pricing tier (SKU) of the Log Analytics workspace')
@allowed([
  'Free'
  'Standard'
  'Premium'
  'PerNode'
  'PerGB2018'
  'Standalone'
  'CapacityReservation'
])
param sku string = 'PerGB2018'

@description('The workspace data retention in days')
@minValue(30)
@maxValue(730)
param retentionInDays int = 30

@description('Resource tags to apply to the Log Analytics workspace')
param tags object = {}

resource logAnalyticsWorkspace 'Microsoft.OperationalInsights/workspaces@2025-02-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    sku: {
      name: sku
    }
    retentionInDays: retentionInDays
  }
}

@description('The resource ID of the Log Analytics workspace')
output id string = logAnalyticsWorkspace.id

@description('The name of the Log Analytics workspace')
output name string = logAnalyticsWorkspace.name

targetScope = 'subscription'

// Parameters
@description('The Azure region for all resources')
param location string

@description('The name of the resource group')
param resourceGroupName string

@description('The name prefix for all resources')
param namePrefix string

@description('The Entra ID (Azure AD) app registration client ID for Easy Auth')
param entraIdClientId string

@description('SKU name for the App Service Plan')
param appServicePlanSkuName string = 'B1'

@description('SKU tier for the App Service Plan')
param appServicePlanSkuTier string = 'Basic'

@description('Runtime stack for the Web App')
param linuxFxVersion string = 'DOTNETCORE|8.0'

@description('SQL Database SKU name')
param sqlDatabaseSkuName string = 'Basic'

@description('SQL Database SKU tier')
param sqlDatabaseSkuTier string = 'Basic'

@description('Log Analytics workspace retention in days')
param logRetentionInDays int = 30

@description('Resource tags')
param tags object = {}

// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

// Wave 1 — No inter-dependencies (all depend only on Resource Group)
module logAnalytics 'modules/monitoring/log-analytics.bicep' = {
  scope: rg
  name: 'log-analytics'
  params: {
    name: '${namePrefix}-log'
    location: location
    retentionInDays: logRetentionInDays
    tags: tags
  }
}

module managedIdentity 'modules/identity/managed-identity.bicep' = {
  scope: rg
  name: 'managed-identity'
  params: {
    name: '${namePrefix}-id'
    location: location
    tags: tags
  }
}

module appServicePlan 'modules/compute/app-service-plan.bicep' = {
  scope: rg
  name: 'app-service-plan'
  params: {
    name: '${namePrefix}-plan'
    location: location
    skuName: appServicePlanSkuName
    skuTier: appServicePlanSkuTier
    tags: tags
  }
}

// Wave 2 — Depends on Wave 1
module appInsights 'modules/monitoring/app-insights.bicep' = {
  scope: rg
  name: 'app-insights'
  params: {
    name: '${namePrefix}-appi'
    location: location
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
    tags: tags
  }
}

module sqlServer 'modules/data/sql-server.bicep' = {
  scope: rg
  name: 'sql-server'
  params: {
    name: '${namePrefix}-sql'
    location: location
    managedIdentityName: '${namePrefix}-id'
    managedIdentityPrincipalId: managedIdentity.outputs.principalId
    tags: tags
  }
}

// Wave 3 — Depends on Wave 2
module sqlDatabase 'modules/data/sql-database.bicep' = {
  scope: rg
  name: 'sql-database'
  params: {
    name: '${namePrefix}-sqldb'
    location: location
    sqlServerName: sqlServer.outputs.name
    skuName: sqlDatabaseSkuName
    skuTier: sqlDatabaseSkuTier
    tags: tags
  }
}

module appService 'modules/compute/app-service.bicep' = {
  scope: rg
  name: 'app-service'
  params: {
    name: '${namePrefix}-app'
    location: location
    appServicePlanId: appServicePlan.outputs.id
    managedIdentityId: managedIdentity.outputs.id
    managedIdentityClientId: managedIdentity.outputs.clientId
    appInsightsConnectionString: appInsights.outputs.connectionString
    entraIdClientId: entraIdClientId
    linuxFxVersion: linuxFxVersion
    tags: tags
  }
}

// Outputs
@description('The name of the resource group')
output resourceGroupName string = rg.name

@description('The default hostname of the web app')
output webAppUrl string = 'https://${appService.outputs.defaultHostName}'

@description('The SQL Server FQDN')
output sqlServerFqdn string = sqlServer.outputs.fullyQualifiedDomainName

@description('The Application Insights connection string')
output appInsightsConnectionString string = appInsights.outputs.connectionString

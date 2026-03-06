using '../main.bicep'

param location = 'westeurope'
param resourceGroupName = 'rg-appservice-demo-dev'
param namePrefix = 'appservice-demo-dev'
param entraIdClientId = '<ENTRA_APP_CLIENT_ID>'
param appServicePlanSkuName = 'B1'
param appServicePlanSkuTier = 'Basic'
param linuxFxVersion = 'DOTNETCORE|8.0'
param sqlDatabaseSkuName = 'Basic'
param sqlDatabaseSkuTier = 'Basic'
param logRetentionInDays = 30
param tags = {
  environment: 'dev'
  project: 'appservice-demo'
}

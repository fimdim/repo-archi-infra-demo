using '../main.bicep'

param location = 'westeurope'
param resourceGroupName = 'rg-appservice-demo-prod'
param namePrefix = 'appservice-demo-prod'
param entraIdClientId = '<ENTRA_APP_CLIENT_ID>'
param appServicePlanSkuName = 'P1v3'
param appServicePlanSkuTier = 'PremiumV3'
param linuxFxVersion = 'DOTNETCORE|8.0'
param sqlDatabaseSkuName = 'S1'
param sqlDatabaseSkuTier = 'Standard'
param logRetentionInDays = 90
param tags = {
  environment: 'prod'
  project: 'appservice-demo'
}

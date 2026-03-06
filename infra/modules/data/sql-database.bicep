@description('Name of the SQL Database')
param name string

@description('Azure region for the database')
param location string

@description('Name of the parent SQL Server')
param sqlServerName string

@description('SKU name (e.g., Basic, S0, P1, GP_Gen5_2)')
param skuName string = 'Basic'

@description('SKU tier (e.g., Basic, Standard, Premium, GeneralPurpose)')
param skuTier string = 'Basic'

@description('Maximum database size in bytes (default: 2 GB)')
param maxSizeBytes int = 2147483648

@description('Resource tags')
param tags object = {}

resource sqlServer 'Microsoft.Sql/servers@2023-08-01' existing = {
  name: sqlServerName
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2023-08-01' = {
  parent: sqlServer
  name: name
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: skuTier
  }
  properties: {
    maxSizeBytes: maxSizeBytes
  }
}

@description('The resource ID of the SQL Database')
output id string = sqlDatabase.id

@description('The name of the SQL Database')
output name string = sqlDatabase.name

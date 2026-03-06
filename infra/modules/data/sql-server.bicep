// Azure SQL Server (logical server) with Microsoft Entra ID-only authentication
// API Version: 2023-08-01

@description('The name of the SQL logical server')
param name string

@description('The Azure region where the SQL server will be deployed')
param location string

@description('The name of the user-assigned managed identity to use as the Azure AD administrator')
param managedIdentityName string

@description('The principal ID (object ID) of the user-assigned managed identity')
param managedIdentityPrincipalId string

@description('Minimum TLS version for the SQL server. Allowed values: None, 1.0, 1.1, 1.2, 1.3')
@allowed(['None', '1.0', '1.1', '1.2', '1.3'])
param minTlsVersion string = '1.2'

@description('Resource tags to apply to the SQL server')
param tags object = {}

// SQL Server resource with Entra ID authentication
resource sqlServer 'Microsoft.Sql/servers@2023-08-01' = {
  name: name
  location: location
  tags: tags
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${resourceId('Microsoft.ManagedIdentity/userAssignedIdentities', managedIdentityName)}': {}
    }
  }
  properties: {
    minimalTlsVersion: minTlsVersion
    publicNetworkAccess: 'Enabled'
    administrators: {
      administratorType: 'ActiveDirectory'
      principalType: 'Application'
      login: managedIdentityName
      sid: managedIdentityPrincipalId
      tenantId: subscription().tenantId
      azureADOnlyAuthentication: true
    }
  }
}

// Firewall rule to allow Azure services and resources to access this server
resource allowAzureServices 'Microsoft.Sql/servers/firewallRules@2023-08-01' = {
  parent: sqlServer
  name: 'AllowAllWindowsAzureIps'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

// Enforce Azure AD-only authentication (removes SQL authentication capability)
resource aadOnlyAuth 'Microsoft.Sql/servers/azureADOnlyAuthentications@2023-08-01' = {
  parent: sqlServer
  name: 'Default'
  properties: {
    azureADOnlyAuthentication: true
  }
}

@description('The resource ID of the SQL server')
output id string = sqlServer.id

@description('The name of the SQL server')
output name string = sqlServer.name

@description('The fully qualified domain name (FQDN) of the SQL server')
output fullyQualifiedDomainName string = sqlServer.properties.fullyQualifiedDomainName

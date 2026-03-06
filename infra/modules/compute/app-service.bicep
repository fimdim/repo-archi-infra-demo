// App Service (Web App) Module
// Deploys an Azure Web App with user-assigned managed identity, Application Insights, and Easy Auth

// Parameters
@description('The name of the web app')
param name string

@description('The Azure region for deployment')
param location string

@description('The resource ID of the App Service Plan')
param appServicePlanId string

@description('The resource ID of the user-assigned managed identity')
param managedIdentityId string

@description('The client ID of the user-assigned managed identity')
param managedIdentityClientId string

@description('The Application Insights connection string')
param appInsightsConnectionString string

@description('The Entra ID (Azure AD) app registration client ID for authentication')
param entraIdClientId string

@description('The runtime stack for the web app')
param linuxFxVersion string = 'DOTNETCORE|8.0'

@description('Resource tags')
param tags object = {}

// App Service (Web App) resource
resource webApp 'Microsoft.Web/sites@2024-04-01' = {
  name: name
  location: location
  tags: tags
  kind: 'app,linux'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentityId}': {}
    }
  }
  properties: {
    serverFarmId: appServicePlanId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersion
      minTlsVersion: '1.2'
      ftpsState: 'Disabled'
      alwaysOn: true
      http20Enabled: true
      appSettings: [
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: appInsightsConnectionString
        }
        {
          name: 'ApplicationInsightsAgent_EXTENSION_VERSION'
          value: '~3'
        }
        {
          name: 'AZURE_CLIENT_ID'
          value: managedIdentityClientId
        }
      ]
    }
  }
}

// Easy Auth configuration using authsettingsV2
resource authSettings 'Microsoft.Web/sites/config@2024-04-01' = {
  name: 'authsettingsV2'
  parent: webApp
  properties: {
    platform: {
      enabled: true
    }
    globalValidation: {
      requireAuthentication: true
      unauthenticatedClientAction: 'RedirectToLoginPage'
    }
    identityProviders: {
      azureActiveDirectory: {
        enabled: true
        registration: {
          clientId: entraIdClientId
          openIdIssuer: 'https://sts.windows.net/${subscription().tenantId}/v2.0'
        }
        validation: {
          allowedAudiences: [
            'api://${entraIdClientId}'
          ]
        }
      }
    }
    login: {
      tokenStore: {
        enabled: true
      }
    }
  }
}

// Outputs
@description('The resource ID of the web app')
output id string = webApp.id

@description('The name of the web app')
output name string = webApp.name

@description('The default hostname of the web app')
output defaultHostName string = webApp.properties.defaultHostName

# Architecture to Infrastructure Demo

Turn an architecture diagram into deployable Azure infrastructure using GitHub Copilot prompt files.

![Architecture Diagram](basic-app-service-architecture-flow.jpeg)

## Overview

This repository demonstrates a three-step workflow that takes a visual architecture diagram and produces production-ready Bicep templates, all driven by reusable GitHub Copilot prompt files.

The infrastructure deploys a **.NET 8 web application** on Azure App Service (Linux) backed by **Azure SQL Database**, secured with **Microsoft Entra ID** authentication (Easy Auth) and **passwordless** database access via a **user-assigned managed identity**. Telemetry flows to **Application Insights** (workspace-based) backed by a **Log Analytics** workspace. All resources deploy to a single region (West Europe by default).

## Architecture Diagram

```mermaid
graph TB
    User["👤 User"]

    subgraph RG["Resource Group"]
        subgraph Compute["Compute"]
            Plan["App Service Plan\n(Microsoft.Web/serverfarms)"]
            App["Web App\n(Microsoft.Web/sites)"]
            Auth["Easy Auth\n(authsettingsV2)"]
        end

        subgraph Identity["Identity"]
            MI["User-Assigned\nManaged Identity\n(Microsoft.ManagedIdentity)"]
        end

        subgraph Data["Data"]
            SQL["SQL Server\n(Microsoft.Sql/servers)"]
            SQLDB["SQL Database\n(Microsoft.Sql/servers/databases)"]
        end

        subgraph Monitoring["Monitoring"]
            LAW["Log Analytics\nWorkspace\n(Microsoft.OperationalInsights)"]
            AppI["Application Insights\n(Microsoft.Insights/components)"]
        end
    end

    EntraID["Microsoft Entra ID"]

    User -- "HTTPS" --> App
    App -- "Easy Auth" --> Auth
    Auth -- "OAuth 2.0" --> EntraID
    Plan -- "hosts" --> App
    MI -- "identity" --> App
    MI -- "AAD admin" --> SQL
    App -- "managed identity\nconnection" --> SQLDB
    SQL -- "contains" --> SQLDB
    App -- "telemetry" --> AppI
    AppI -- "ingestion" --> LAW
```

## Resource Inventory

| Resource | Bicep Type | Module File | SKU / Tier | Purpose |
|----------|-----------|-------------|------------|---------|
| Resource Group | `Microsoft.Resources/resourceGroups` | `main.bicep` | — | Subscription-scoped deployment container |
| App Service Plan | `Microsoft.Web/serverfarms` | `modules/compute/app-service-plan.bicep` | B1 Basic (dev) / P1v3 PremiumV3 (prod) | Linux hosting plan for the Web App |
| Web App | `Microsoft.Web/sites` | `modules/compute/app-service.bicep` | — | .NET 8 application with Easy Auth, HTTPS-only, TLS 1.2 |
| Easy Auth | `Microsoft.Web/sites/config` (authsettingsV2) | `modules/compute/app-service.bicep` | — | Microsoft Entra ID authentication for the Web App |
| SQL Server | `Microsoft.Sql/servers` | `modules/data/sql-server.bicep` | — | Logical SQL server with Entra ID-only authentication |
| SQL Database | `Microsoft.Sql/servers/databases` | `modules/data/sql-database.bicep` | Basic (dev) / S1 Standard (prod) | Relational data store |
| User-Assigned Managed Identity | `Microsoft.ManagedIdentity/userAssignedIdentities` | `modules/identity/managed-identity.bicep` | — | Passwordless auth to SQL, assigned to Web App |
| Log Analytics Workspace | `Microsoft.OperationalInsights/workspaces` | `modules/monitoring/log-analytics.bicep` | PerGB2018 | Centralized log storage (30d dev / 90d prod retention) |
| Application Insights | `Microsoft.Insights/components` | `modules/monitoring/app-insights.bicep` | — | Workspace-based APM and telemetry |

## Parameters Reference

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `location` | string | — | The Azure region for all resources |
| `resourceGroupName` | string | — | The name of the resource group |
| `namePrefix` | string | — | The name prefix for all resources |
| `entraIdClientId` | string | — | The Entra ID (Azure AD) app registration client ID for Easy Auth |
| `appServicePlanSkuName` | string | `B1` | SKU name for the App Service Plan |
| `appServicePlanSkuTier` | string | `Basic` | SKU tier for the App Service Plan |
| `linuxFxVersion` | string | `DOTNETCORE\|8.0` | Runtime stack for the Web App |
| `sqlDatabaseSkuName` | string | `Basic` | SQL Database SKU name |
| `sqlDatabaseSkuTier` | string | `Basic` | SQL Database SKU tier |
| `logRetentionInDays` | int | `30` | Log Analytics workspace retention in days |
| `tags` | object | `{}` | Resource tags applied to all resources |

### Environment Comparison

| Setting | Dev | Prod |
|---------|-----|------|
| App Service Plan SKU | B1 (Basic) | P1v3 (PremiumV3) |
| SQL Database SKU | Basic | S1 (Standard) |
| Log Retention | 30 days | 90 days |
| Region | West Europe | West Europe |

> **Note:** Replace `<ENTRA_APP_CLIENT_ID>` in the parameter files with your Entra ID app registration client ID before deploying.

## Key Design Decisions

- **Entra ID-only SQL authentication** — SQL password authentication is completely disabled (`azureADOnlyAuthentication: true`). The user-assigned managed identity is set as the AAD administrator, eliminating credential management.
- **User-assigned managed identity** — A dedicated identity (`Microsoft.ManagedIdentity/userAssignedIdentities`) is used instead of system-assigned, providing explicit lifecycle control. It is assigned to both the Web App (for outbound auth) and the SQL Server (as AAD admin).
- **Easy Auth with Microsoft Entra ID** — Built-in App Service authentication (`authsettingsV2`) redirects unauthenticated users to the Entra ID login page. Token store is enabled for session management.
- **Workspace-based Application Insights** — Application Insights is linked to a Log Analytics workspace (`IngestionMode: LogAnalytics`), which is the required mode for new deployments and provides unified querying with KQL.
- **HTTPS-only with TLS 1.2** — `httpsOnly: true` and `minTlsVersion: '1.2'` are enforced on the Web App. FTPS is fully disabled (`ftpsState: 'Disabled'`).
- **Linux App Service** — The plan uses `kind: 'linux'` with `reserved: true`, running .NET 8 via `DOTNETCORE|8.0`.
- **Public endpoints** — No virtual network integration or private endpoints are configured. The SQL Server allows Azure services via firewall rule (`0.0.0.0`). Suitable for dev/demo; production hardening may add VNet integration and private endpoints.
- **Environment-specific sizing** — Dev uses cost-effective Basic/B1 SKUs while prod uses PremiumV3/Standard SKUs with longer log retention.

## Deployment Dependencies

```
Level 0 (no dependencies):
  Resource Group

Level 1 (depends on Resource Group):
  Log Analytics Workspace, User-Assigned Managed Identity, App Service Plan

Level 2 (depends on Level 1):
  Application Insights        → Log Analytics Workspace
  SQL Server                   → User-Assigned Managed Identity

Level 3 (depends on Level 2):
  SQL Database                 → SQL Server
  Web App + Easy Auth          → App Service Plan, Managed Identity, Application Insights
```

## Workflow

### Step 1 — Identify Azure Resources

**Prompt:** `.github/prompts/1-identify-azure-resources.prompt.md`

Analyzes an architecture image or markdown file and produces a structured inventory of all Azure resources, including:

- Resource types with official Azure resource provider names
- Counts, regions, and availability zones
- Dependency graph and deployment order
- Network topology
- A JSON resource list for automation

### Step 2 — Generate Bicep Templates

**Prompt:** `.github/prompts/2-generate-bicep-templates.prompt.md`

Takes the resource inventory from Step 1 and generates Bicep modules using an orchestrator-subagent pattern:

- Groups resources into parallel generation waves based on dependencies
- Launches subagents via the `Azure IaC Generator` to produce Bicep for each resource
- Assembles a modular `infra/` folder structure with `main.bicep`, parameter files, and categorized modules
- Validates the output with `az bicep build` and `az bicep lint`

### Step 3 — Generate Architecture Documentation

**Prompt:** `.github/prompts/3-generate-architecture-doc.prompt.md`

Scans the generated Bicep templates and produces a markdown architecture document containing:

- A Mermaid architecture diagram
- Resource inventory table
- Parameters reference
- Key design decisions
- Deployment dependency order

## Getting Started

1. Open this repository in VS Code with GitHub Copilot enabled.
2. Place your architecture diagram (image or markdown) in the repo root.
3. Run each prompt file in order using Copilot Chat (Agent mode recommended):
   - **Prompt 1** → generates the resource inventory
   - **Prompt 2** → generates the Bicep templates under `infra/`
   - **Prompt 3** → generates the architecture documentation

## Deploying

```bash
# Deploy to dev
az deployment sub create \
  --location westeurope \
  --template-file infra/main.bicep \
  --parameters infra/parameters/dev.bicepparam

# Deploy to prod
az deployment sub create \
  --location westeurope \
  --template-file infra/main.bicep \
  --parameters infra/parameters/prod.bicepparam
```

## Project Structure

```
infra/
├── main.bicep                          # Orchestrator — subscription-scoped
├── modules/
│   ├── compute/
│   │   ├── app-service-plan.bicep      # Linux App Service Plan
│   │   └── app-service.bicep           # Web App with auth & monitoring
│   ├── data/
│   │   ├── sql-server.bicep            # SQL Server (Entra ID-only)
│   │   └── sql-database.bicep          # SQL Database
│   ├── identity/
│   │   └── managed-identity.bicep      # User-assigned managed identity
│   └── monitoring/
│       ├── log-analytics.bicep         # Log Analytics workspace
│       └── app-insights.bicep          # Application Insights
└── parameters/
    ├── dev.bicepparam                  # Dev environment config
    └── prod.bicepparam                 # Prod environment config
```

## Prerequisites

- [VS Code](https://code.visualstudio.com/) with [GitHub Copilot](https://github.com/features/copilot)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) with the Bicep extension (`az bicep install`)
- An Azure subscription
- An [Entra ID app registration](https://learn.microsoft.com/entra/identity-platform/quickstart-register-app) for Easy Auth
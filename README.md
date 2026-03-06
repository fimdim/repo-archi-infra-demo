# Architecture to Infrastructure Demo

Turn an architecture diagram into deployable Azure infrastructure using GitHub Copilot prompt files.

![Architecture Diagram](basic-app-service-architecture-flow.jpeg)

## Overview

This repository demonstrates a three-step workflow that takes a visual architecture diagram and produces production-ready Bicep templates, all driven by reusable GitHub Copilot prompt files.

## Generated Infrastructure

The workflow produces modular Bicep templates that deploy the following Azure resources:

| Resource | Module | Description |
|----------|--------|-------------|
| Resource Group | `main.bicep` | Subscription-scoped deployment target |
| App Service Plan | `modules/compute/app-service-plan.bicep` | Linux hosting plan (B1 dev / P1v3 prod) |
| Web App | `modules/compute/app-service.bicep` | .NET 8 app with Easy Auth, HTTPS-only, TLS 1.2 |
| SQL Server | `modules/data/sql-server.bicep` | Entra ID-only authentication, no SQL passwords |
| SQL Database | `modules/data/sql-database.bicep` | Basic (dev) / Standard S1 (prod) |
| Managed Identity | `modules/identity/managed-identity.bicep` | User-assigned identity for RBAC and SQL admin |
| Log Analytics | `modules/monitoring/log-analytics.bicep` | Centralized logging (30d dev / 90d prod retention) |
| Application Insights | `modules/monitoring/app-insights.bicep` | Workspace-based APM telemetry |

### Deployment Waves

Resources are deployed in dependency order:

1. **Wave 1** — Log Analytics, Managed Identity, App Service Plan (no inter-dependencies)
2. **Wave 2** — Application Insights (→ Log Analytics), SQL Server (→ Managed Identity)
3. **Wave 3** — SQL Database (→ SQL Server), Web App (→ Plan, Identity, App Insights)

### Security Highlights

- Entra ID-only SQL Server authentication (no SQL passwords)
- HTTPS enforced with TLS 1.2 minimum
- FTP disabled on App Service
- User-assigned managed identity (no shared credentials)
- Easy Auth with Entra ID / OAuth 2.0

### Environment Parameters

| Setting | Dev | Prod |
|---------|-----|------|
| App Service Plan SKU | B1 (Basic) | P1v3 (PremiumV3) |
| SQL Database SKU | Basic | S1 (Standard) |
| Log Retention | 30 days | 90 days |
| Region | West Europe | West Europe |

> **Note:** Replace `<ENTRA_APP_CLIENT_ID>` in the parameter files with your Entra ID app registration client ID before deploying.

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
# Architecture to Infrastructure Demo

Turn an architecture diagram into deployable Azure infrastructure using GitHub Copilot prompt files.

![Architecture Diagram](basic-app-service-architecture-flow.jpeg)

## Overview

This repository demonstrates a three-step workflow that takes a visual architecture diagram and produces production-ready Bicep templates, all driven by reusable GitHub Copilot prompt files.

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

## Prerequisites

- [VS Code](https://code.visualstudio.com/) with [GitHub Copilot](https://github.com/features/copilot)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) with the Bicep extension (`az bicep install`)
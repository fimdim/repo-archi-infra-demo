---
description: "Generate or update a markdown architecture document from Bicep templates"
---

# Generate Architecture Documentation from Bicep Templates

You are an Azure Solutions Architect and technical writer. Your task is to analyze the Bicep templates in this repository and **generate or update a markdown file** that documents the deployed architecture, including a Mermaid diagram.

## Input

Scan all Bicep files under the `infra/` directory:

{{{ folder infra }}}

If an existing architecture markdown file is provided below, update it instead of creating a new one:

{{{ file architecture-doc }}}

## Analysis Steps

1. **Parse every `.bicep` file** — identify all Azure resources, their types (`Microsoft.*`), parameters, outputs, and module references.
2. **Map resource relationships** — determine dependencies from module outputs wired to other module parameters, `dependsOn`, and resource ID references.
3. **Extract configuration details** — SKUs, runtime stacks, authentication settings, networking rules, managed identities, and monitoring integrations.
4. **Identify traffic and data flows** — how requests enter the system, pass through components, and how telemetry/data flows between resources.

## Output

Generate (or update) a single markdown file with the following sections. Use clear, concise language.

### 1. Title and Overview

- A descriptive title for the architecture.
- A short paragraph summarizing what the infrastructure does, the key design decisions, and which Azure regions/services are involved.

### 2. Architecture Diagram (Mermaid)

Produce a `graph TB` (top-to-bottom) Mermaid diagram that:
- Groups resources into logical subgraphs (e.g., Monitoring, Web Tier, Networking).
- Shows every Azure resource found in the Bicep files as a node, labeled with its resource type and name parameter.
- Draws arrows representing relationships: traffic flow, monitoring connections, identity assignments, and module dependencies.
- Uses clear, readable node IDs and labels.

Wrap the diagram in a fenced Mermaid code block:

````
```mermaid
graph TB
    ...
```
````

### 3. Resource Inventory

A markdown table listing every Azure resource:

| Resource | Bicep Type | Module File | SKU / Tier | Purpose |
|----------|-----------|-------------|------------|---------|

### 4. Parameters Reference

A table of all top-level parameters across the templates:

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|

### 5. Key Design Decisions

Bullet list of notable architectural choices visible in the templates, such as:
- Authentication method (e.g., Easy Auth with Entra ID)
- Managed identity usage
- Monitoring strategy (App Insights + Log Analytics)
- SKU selections and their implications
- HTTPS-only enforcement, Linux vs. Windows, runtime versions

### 6. Deployment Dependencies

Show the deployment order using a dependency graph:

```
Level 0: [resources with no dependencies]
Level 1: [resources depending on Level 0]
...
```

## Rules

- **If updating an existing file**: preserve any hand-written sections not covered above (e.g., prerequisites, contributing guidelines). Only regenerate the sections listed above.
- **If creating a new file**: write the file to `README.md` at the repository root.
- Do not invent resources that are not present in the Bicep files.
- Keep the Mermaid diagram readable — avoid overly long labels or deeply nested subgraphs.
- Use the parameter descriptions from `@description()` decorators when available.

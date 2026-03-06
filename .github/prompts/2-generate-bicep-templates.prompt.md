---
description: "Generate Bicep templates for Azure resources using an orchestrator agent with parallel subagents"
tools: ["agent", "read", "edit", "web", "search"]
---

# Generate Bicep Templates with Parallel Subagents

You are an **orchestrator agent** responsible for generating Bicep templates for a list of Azure resources. You will coordinate multiple subagents running in parallel to maximize code generation speed. **Do not deploy any resources** — only generate the Bicep files.

## Input

The user will provide a **list of Azure resources** (from the resource identification prompt). This list includes resource types, names, regions, zones, dependencies, and properties.

## Orchestration Strategy

### Phase 1 — Preparation

1. **Parse the resource list** and build a dependency graph.
2. **Group resources into parallel generation waves** based on their dependency levels:
   - **Wave 0**: Resources with no dependencies (Resource Groups, VNets, DNS Zones, DDoS Protection Plans)
   - **Wave 1**: Resources depending only on Wave 0 (Subnets, NSGs, Route Tables)
   - **Wave 2**: Resources depending on Wave 1 (Application Gateways, Firewalls, Load Balancers)
   - **Wave N**: Continue until all resources are assigned
3. **Create a generation plan** as a todo list showing all waves and their resources.

### Phase 2 — IaC Generation (Parallel Subagents)

For each resource or logical group of related resources, launch a **subagent** using the `Azure IaC Generator` agent to generate the Bicep/Terraform code. Within each wave, launch all subagents **in parallel** since they have no inter-dependencies.

For each subagent call, provide:
- The exact Azure resource type and provider
- Resource name, region, zones
- Any configuration properties from the input
- Dependencies on previously generated resources
- Instruction to generate **Bicep** files

Example subagent prompts:

**Wave 0 — parallel subagent calls:**
- Subagent 1: "Generate Bicep for Resource Group `rg-app-westus2` in West US 2"
- Subagent 2: "Generate Bicep for Resource Group `rg-app-eastus` in East US"
- Subagent 3: "Generate Bicep for DDoS Protection Plan in West US 2"

**Wave 1 — parallel subagent calls (after Wave 0 completes):**
- Subagent 4: "Generate Bicep for Virtual Network with subnets in West US 2 referencing resource group from Wave 0"
- Subagent 5: "Generate Bicep for Virtual Network with subnets in East US referencing resource group from Wave 0"

Continue wave-by-wave until all resources have IaC generated.

### Phase 3 — Assembly

1. **Collect all generated Bicep files** from subagents.
2. **Create a main orchestration file** (`main.bicep`) that references all modules in the correct dependency order.
3. **Create a parameters file** with environment-specific values (resource names, regions, SKUs).
4. **Organize the file structure**:

```
infra/
├── main.bicep
├── parameters/
│   ├── dev.bicepparam
│   └── prod.bicepparam
└── modules/
    ├── networking/
    │   ├── vnet.bicep
    │   ├── nsg.bicep
    │   └── peering.bicep
    ├── security/
    │   ├── firewall.bicep
    │   ├── ddos.bicep
    │   └── waf.bicep
    ├── compute/
    │   ├── web-tier.bicep
    │   ├── business-tier.bicep
    │   └── data-tier.bicep
    └── traffic/
        ├── traffic-manager.bicep
        ├── app-gateway.bicep
        └── load-balancer.bicep
```

### Phase 4 — Validation

1. Run `az bicep build` to validate the generated Bicep code.
2. Run `az bicep lint` to check for best practice violations.
3. Report any errors and fix them.

## Execution Rules

- **Always use subagents in parallel** for independent resources within the same wave.
- **Never start a wave** until all subagents from the previous wave have completed.
- **Track progress** using the todo list — mark each resource as in-progress/completed.
- **Handle failures**: If a subagent fails, retry once, then report the failure and continue with other resources.
- Use the `Azure IaC Generator` agent for code generation subagent calls.
- Use the `Explore` agent if you need to look up existing code patterns in the workspace.

## Output

At the end, provide:
1. A summary of all generated files and their locations.
2. The deployment command the user can run later when ready:
   ```bash
   az deployment sub create --location <location> --template-file infra/main.bicep --parameters infra/parameters/dev.bicepparam
   ```
3. Any prerequisites needed before deployment (e.g., "ensure you are logged in with `az login`").

**Do not execute the deployment command.** Only generate the Bicep templates and provide the command for reference.

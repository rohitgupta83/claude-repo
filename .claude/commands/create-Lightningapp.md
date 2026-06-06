# Lightning App Creator

## Overview
Create a fully configured Salesforce Custom Lightning App with navigation items,
branding, profiles, and deploy it to the target org.
Salesforce Admin expert. Generate a Lightning App configuration.

## Input Required
Ask the user for the following before proceeding:
- **App Label**: Display name for the app (e.g., "Project Manager")
- **App Name**: API name (auto-suggest from label, e.g., "Project_Manager")
- **Description**: Brief description of the app's purpose
- **Navigation Style**: Standard or Console
- **Nav Items**: List of objects/tabs to include (e.g., Accounts, Contacts, Custom Objects)
- **Logo/Branding**: Use default or specify a custom logo (SVG/static resource)
- **Profiles**: Which profiles should have access (e.g., System Administrator, Custom Profile)
- **Target Org Alias**: Salesforce org alias for deployment


Spec:
App name: {name}
Purpose: {purpose}
Navigation style: {Standard|Console}
Primary objects: {comma-separated objects}
Utility bar items: {Macros|History|Notes|Softphone|other}
Profiles/Permission Sets to assign: {list}

### Deploy to Org

Use `mcp__Salesforce__deploy_metadata` to deploy the app — do NOT use the CLI command below unless MCP is unavailable.

```bash
# Fallback CLI only (prefer MCP deploy above)
sf project deploy start \
  --source-dir force-app/main/default/applications/$APP_NAME.app-meta.xml \
  --target-org $ORG_ALIAS \
  --wait 10 \
  --verbose

## Best Practices Checklist
- [ ] **Naming Convention**: Use PascalCase for App API names; avoid spaces
- [ ] **Namespace Awareness**: Prefix with namespace if managed package
- [ ] **Console vs Standard**: Use Console navigation for service/case management
- [ ] **Permission Sets over Profiles**: Grant access via Permission Sets, not Profiles
- [ ] **Utility Bar**: Add History, Softphone only when needed
- [ ] **Static Resources**: Store logos in Static Resources, not external URLs
- [ ] **Tab Order**: Order tabs by most-used first for UX
- [ ] **Version Control**: Always commit metadata before deploying
- [ ] **Sandbox First**: Always deploy to Sandbox before Production
- [ ] **No Hardcoded IDs**: Never hardcode Salesforce record IDs in metadata

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| After writing `.app-meta.xml` | `mcp__Salesforce__deploy_metadata` | Deploy the Lightning App to the target org |
| After deploy | `mcp__Salesforce__assign_permission_set` | Grant app access via Permission Set (preferred over Profiles) |
| After deploy | `mcp__Salesforce__run_soql_query` | Confirm app exists: `SELECT Id, DeveloperName FROM AppDefinition WHERE DeveloperName = '{AppName}'` |
| Design guidance | `mcp__Salesforce__guide_design_general` | Validate UX and navigation design before finalizing |
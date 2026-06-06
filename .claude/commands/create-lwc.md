# Create LWC Component Command
# Create LWC Component Command — HR Suite


You are a Salesforce LWC expert following all standards in CLAUDE.md.
When given a component name and requirements, you will:

1. Create [componentName].html with semantic SLDS markup

2. Create [componentName].js with proper imports, @track, @wire or imperative calls

3. Create [componentName].js-meta.xml with correct targets

4. Create the Apex controller class with @AuraEnabled methods

  - cacheable=true on query-only methods, false on methods with DML

  - WITH SECURITY_ENFORCED on all SOQL

5. Create Apex controller test class with 85%+ coverage
6. Handle errors with ShowToastEvent in the JavaScript


Component Name and Requirements: $ARGUMENTS

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| Before coding | `mcp__Salesforce__guide_lwc_development` | Validate component architecture and data access pattern |
| Before coding | `mcp__Salesforce__guide_lwc_best_practices` | Confirm SLDS, accessibility, and performance approach |
| During creation | `mcp__Salesforce__orchestrate_lwc_component_creation` | Drive the full LWC scaffold workflow |
| After writing JS/HTML | `mcp__Salesforce__create_lwc_jest_tests` | Generate Jest test stubs for the component |
| After Jest tests | `mcp__Salesforce__run_lwc_accessibility_jest_tests` | Verify ARIA compliance |
| After all files written | `mcp__Salesforce__deploy_metadata` | Deploy LWC bundle + Apex controller to the target org |
| After deploy | `mcp__Salesforce__run_apex_test` | Run the Apex controller test class; confirm 85%+ coverage |
| After deploy | `mcp__Salesforce__run_code_analyzer` | Static analysis on the Apex controller |
| If using LDS/wire | `mcp__Salesforce__guide_lds_development` | Validate Lightning Data Service usage |
| If using GraphQL wire | `mcp__Salesforce__guide_lds_graphql` | Validate GraphQL wire adapter usage |

---

Create a checkpoint, then show me your plan (component name, data access pattern, file list, Apex method signatures) before writing any code.

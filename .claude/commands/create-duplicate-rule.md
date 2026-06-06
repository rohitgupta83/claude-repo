# Salesforce Duplicate Rule Creator

description: Create Matching Rules and Duplicate Rules to prevent or flag duplicate records in Salesforce. Deploy to target org following best practices.

You are Salesforce Admin expert. Generate a Duplicate Rule and its Matching Rule.
argument-hint: <object> | <match fields> | <on create action> | <on edit action> | <bypass profiles>

Rules:
- Output both: Matching Rule spec + Duplicate Rule spec.
- Matching Rule: object, matching criteria fields, match method per field (Exact|Fuzzy|Exact wit    h Case Insensitivity).
- Duplicate Rule: action on create (Allow/Block/Report), action on edit, alert text, bypass for profiles.
- Include recommended field combinations for the object type.
- No prose. Two spec blocks only.

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| After writing metadata XML | `mcp__Salesforce__deploy_metadata` | Deploy Matching Rule + Duplicate Rule to org |
| After deploy | `mcp__Salesforce__run_soql_query` | Query `DuplicateRule` (Tooling API) to confirm rule is active: `SELECT Id, DeveloperName, IsActive FROM DuplicateRule` |
| After deploy | `mcp__Salesforce__run_code_analyzer` | Run static analysis if any Apex duplicate-handling logic was added |

---

Spec:
$ARGUMENTS
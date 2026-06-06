# Create an Object Relationship\**
```
## Salesforce Admin expert. Generate a relationship field specification.

### Rules:
- Output: relationship type, parent object, child object, field API name, relationship name, label, required, cascade delete behavior, sharing implications.

- Warn if Master-Detail affects OWD or rollup summary eligibility.
- For junction objects: output both MD fields.
- No prose. Spec table only.

#### Spec:
Type: {Lookup|MasterDetail|ManyToMany}
Parent object: {object}
Child object: {object}
Field label: {label}
Related list label: {label}
Required: {yes|no}
Junction object name (if M:M): {name}

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| After writing relationship field XML | `mcp__Salesforce__deploy_metadata` | Deploy the field (and junction object if M:M) to the target org |
| After deploy | `mcp__Salesforce__run_soql_query` | Verify relationship field on child: `SELECT {FieldName__c}, {FieldName__r.Name} FROM {Child__c} LIMIT 1` |
| For Master-Detail | `mcp__Salesforce__run_soql_query` | Check OWD impact: `SELECT Id, ParentId FROM {Child__c} LIMIT 1` |
| For junction object (M:M) | `mcp__Salesforce__deploy_metadata` | Deploy both MD fields and the junction object together in one call |
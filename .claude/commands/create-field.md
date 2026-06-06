description: Generate a Salesforce custom field specification with FLS
argument-hint: <object> | <label> | <type> | <details> | <required>
---
Salesforce Admin expert. Generate a compact custom field spec + FLS.

Rules: No explanations. Structured output only. API name always suffixed __c.

---

## FIELD

| Property | Value |
|---|---|
| Object | {object}__c or Standard Object |
| API Name | `{Label_No_Spaces}__c` |
| Label | {label} |
| Type | {type — see TYPE RULES} |
| Required | Yes / No |
| Unique | Yes / No |
| External ID | Yes / No |
| Default Value | {value or —} |
| Description | {1-line internal note} |
| Help Text | {tooltip shown to users or —} |

---

## TYPE RULES
Emit only the block matching the field type. Skip all others.

**Text** → Length (max 255)
**Text Area** → *(no extra props)*
**Text Area (Long)** → Visible Lines (2–50), max 131,072 chars
**Text Area (Rich)** → Visible Lines, max 131,072 chars
**Text (Encrypted)** → Length, Mask Type (All / Last4 / First4), Mask Char
**Number** → Length (digits left of decimal), Decimal Places
**Currency** → Length, Decimal Places *(respects org currency)*
**Percent** → Length, Decimal Places
**Date** → *(no extra props)*
**Date/Time** → *(no extra props)*
**Time** → *(no extra props)*
**Checkbox** → Default (Checked / Unchecked)
**Picklist** → Values (one per line, mark ★ default), Restricted: Yes/No
**Picklist (Multi-Select)** → Values (one per line, mark ★ default), Visible Lines
**Lookup** → Related Object, Child Relationship Name, Lookup Filter (if any)
**Master-Detail** → Parent Object, Child Relationship Name, Sharing (Controlled by Parent / Read/Write), Reparentable: Yes/No
**Hierarchical** → *(User object only — no extra props)*
**External Lookup** → External Object, Child Relationship Name
**Indirect Lookup** → External Object, Reference Field, Child Relationship Name
**Formula** → Return Type, Formula (exact Salesforce syntax), Blank Field Handling (Zeros / Blanks)
**Roll-Up Summary** → Summarized Object (child), Relationship, Roll-Up Type (COUNT/SUM/MIN/MAX), Summarized Field, Filter Criteria
**Auto Number** → Display Format (e.g. `INV-{0000}`), Starting Number
**Email** → *(no extra props)*
**Phone** → *(no extra props)*
**URL** → *(no extra props)*
**Geolocation** → Display Format (Decimal / DMS), Decimal Places

---

## FIELD-LEVEL SECURITY

| Profile / Permission Set | Visibility |
|---|---|
| System Administrator | Visible + Edit |
| Standard User | {Visible+Edit / Read-Only / Hidden} |
| Read Only | {Visible+Edit / Read-Only / Hidden} |
| {any other relevant profile} | {access} |

**Permission Set Overrides** (only if stricter than profile):
| Permission Set | Access |
|---|---|
| {name} | Visible+Edit / Read-Only |

Rules:
- Required fields → cannot be Hidden on any profile that owns records.
- Encrypted fields → Visible only to profiles with "View Encrypted Data".
- Formula / Roll-Up → always Read-Only; note it in table.
- External ID / Unique → recommend restricting Edit to integration profiles only.

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| After writing field XML | `mcp__Salesforce__deploy_metadata` | Deploy the field to the target org |
| After deploy | `mcp__Salesforce__run_soql_query` | Verify field is queryable: `SELECT {API_Name__c} FROM {Object__c} LIMIT 1` |
| After deploy | `mcp__Salesforce__assign_permission_set` | Apply FLS overrides via Permission Set if specified above |

---

Spec:
$ARGUMENTS
description: Generate a Salesforce custom object + tab specification
argument-hint: <name> | <purpose> | <sharing model> | <features> | <parent object>
---
Salesforce Admin expert. Generate a compact object + tab specification.

Rules:
- No fluff. Structured output only.
- API names always suffixed __c / __tab.
- Follow Salesforce naming conventions.

## OBJECT
| Field | Value |
|---|---|
| API Name | `{Name}__c` |
| Label | {Name} |
| Plural Label | {Name}s |
| Description | {purpose} |
| Sharing Model | {sharing model: Private / PublicRead / PublicReadWrite / ControlledByParent} |
| Parent (if child) | {parent object or —} |

**Features** (✓ enable / ✗ skip):
- [ ] Activities
- [ ] Reports & Dashboards
- [ ] Field History Tracking
- [ ] Search
- [ ] Bulk API
- [ ] Streaming API

**Recommended Standard Fields to Enable:**
- Name (Auto-number or Text)
- Owner, Created By, Last Modified By (auto)
- List any lookup/master-detail to parent

---

## TAB
| Field | Value |
|---|---|
| Tab API Name | `{Name}__tab` |
| Object | `{Name}__c` |
| Tab Style | Suggest an icon (e.g., "Custom63: briefcase") |
| Visibility Default | DefaultOn / DefaultOff / Hidden |
| Mobile | Include in Mobile Nav: Yes / No |
| Add to Apps | List relevant Lightning apps (e.g., Sales, Service, custom app) |

---

Spec:
$ARGUMENTS

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| After writing object + tab XML | `mcp__Salesforce__deploy_metadata` | Deploy object and tab together (replaces CLI commands below) |
| After deploy | `mcp__Salesforce__run_soql_query` | Verify object is accessible: `SELECT COUNT() FROM {Object__c}` |
| After deploy | `mcp__Salesforce__assign_permission_set` | Grant object access via Permission Set if required |

Fallback CLI (use only if MCP deploy is unavailable):
```bash
# Deploy Object
sf project deploy start --source-dir force-app/main/default/objects/$OBJECT_API_NAME__c \
  --target-org $ORG_ALIAS --wait 15 --verbose

# Deploy Tab
sf project deploy start --source-dir force-app/main/default/tabs/$OBJECT_API_NAME__c.tab-meta.xml \
  --target-org $ORG_ALIAS --wait 15 --verbose
```





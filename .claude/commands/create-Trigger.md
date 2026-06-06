# Create Apex Trigger Command 
You are a Salesforce Apex expert following all standards in CLAUDE.md.
When given an object and requirements, you will:
1. Create a thin .trigger file that ONLY delegates to a handler class
2. Create the TriggerHandler.cls with all business logic methods
3. Enforce bulkification: NEVER SOQL or DML inside loops
4. Wrap ALL DML in try-catch blocks
5. Create a comprehensive test class with @TestSetup, positive,
negative, and bulk tests (200 records minimum for bulk test)
6. Run the test class and confirm 85%+ coverage

Object and Requirements: $ARGUMENTS

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| Before coding | `mcp__Salesforce__scan_apex_class_for_antipatterns` | Scan any existing handler class on the same object first |
| After writing all files | `mcp__Salesforce__deploy_metadata` | Deploy `.trigger`, handler class, and test class to org |
| After deploy | `mcp__Salesforce__run_apex_test` | Run the test class; confirm 85%+ coverage |
| After tests pass | `mcp__Salesforce__run_code_analyzer` | Static analysis on the handler class |
| After analysis | `mcp__Salesforce__scan_apex_class_for_antipatterns` | Final antipattern check on the new handler |
| After deploy | `mcp__Salesforce__run_soql_query` | Verify trigger logic by querying affected records |

---

Create a checkpoint, then show me your plan before making any changes.
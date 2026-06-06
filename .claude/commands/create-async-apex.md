   # Create Async Apex Command

      - **Scheduled**: Time-based execution via Schedulable interface

   2. Create the appropriate Apex class(es) following the pattern rules below

   3. Enforce bulkification in ALL patterns:
      - NEVER SOQL or DML inside loops
      - Use collections (List, Map, Set) for all data operations
      - Respect governor limits per transaction scope

4. Wrap ALL DML and callouts in try-catch blocks with proper exception logging

5. Create a comprehensive test class with:
   - `@TestSetup` for shared data setup
   - Positive test: happy path execution
   - Negative test: error/exception handling
   - Bulk test: 200 records minimum
   - Scheduler/enqueue test: `Test.startTest()` / `Test.stopTest()` wrapping
   - For Batch: `Database.executeBatch()` inside `Test.startTest()`
   - For Scheduled: `Test.scheduledApex()` or `System.schedule()` pattern
   - For Queueable: `System.enqueueJob()` inside `Test.startTest()`
   - For @future: direct method call inside `Test.startTest()`

6. Run the test class and confirm 85%+ coverage

---

## Pattern-Specific Rules

### @future Method
- Must be `static` and `void`
- Parameters: only primitives or collections of primitives (no sObjects)
- Annotate with `@future` or `@future(callout=true)` for HTTP callouts
- Cannot be called from Batch context

### Queueable Apex
- Implement `Queueable` interface (and `Database.AllowsCallouts` if needed)
- Use `execute(QueueableContext context)` method signature
- Support job chaining via `System.enqueueJob(new NextJob())` inside execute
- Store state via instance variables (not static)

### Batch Apex
- Implement `Database.Batchable<SObject>` (or `Iterable`)
- Three required methods: `start`, `execute`, `finish`
- `start` returns `Database.QueryLocator` or `Iterable`
- Default batch size: 200; customise in `Database.executeBatch(job, size)`
- Use `Database.Stateful` when state must persist across chunks
- Trigger downstream jobs from `finish` if needed

### Scheduled Apex
- Implement `Schedulable` interface
- Use `execute(SchedulableContext context)` method signature
- Schedule via: `System.schedule('Job Name', CRON_EXP, new MyJob())`
- Typically delegates to a Batch or Queueable inside `execute`
- CRON format: `Seconds Minutes Hours Day Month Weekday Year`

---

## Deliverables Checklist
- [ ] Primary async class (handler / processor)
- [ ] Invocation helper or thin trigger (if object-driven)
- [ ] Test class with @TestSetup + positive + negative + bulk tests
- [ ] Inline comments explaining governor-limit decisions
- [ ] CRON expression or enqueue call example in comments (where applicable)

---

## MCP Tool Integration

Run these MCP tools at the indicated steps — do not skip them.

| Step | MCP Tool | When |
|---|---|---|
| Before coding | `mcp__Salesforce__scan_apex_class_for_antipatterns` | Scan any existing class on the same object first |
| After writing all classes | `mcp__Salesforce__deploy_metadata` | Deploy trigger, handler, and test class to org |
| After deploy | `mcp__Salesforce__run_apex_test` | Run the test class; confirm 85%+ coverage |
| After tests pass | `mcp__Salesforce__run_code_analyzer` | Run static analysis on all new Apex files |
| After deploy | `mcp__Salesforce__run_soql_query` | Verify expected records/state in the org |

---

## Arguments
Async Type and Object/Requirements: $ARGUMENTS

---

Create a checkpoint, then show me your plan (pattern choice + class names + method signatures) before writing any code.
@IsTest
private class StaleCandidateCleanupBatchTest {

    // ─── shared test data ────────────────────────────────────────────────────

    @TestSetup
    static void makeData() {
        // Step 1: insert all candidates with a non-terminal status so the trigger
        // does NOT stamp Status_Changed_Date__c during the initial insert.
        List<Candidate__c> candidates = new List<Candidate__c>();

        // Fresh reject — will move to Rejected today; stays within the 90-day window
        candidates.add(new Candidate__c(
            Name      = 'Fresh Reject',
            Email__c  = 'fresh@example.com',
            Phone__c  = '(555) 000-0001',
            Status__c = 'New'
        ));

        // Pre-archived — batch must skip it (Is_Archived__c = TRUE is excluded by query)
        // Email__c null is allowed because validation rule bypasses archived records
        candidates.add(new Candidate__c(
            Name           = 'Already Archived',
            Status__c      = 'New',
            Is_Archived__c = true
        ));

        // 210 stale records — will be backdated to 91 days past the cutoff
        for (Integer i = 1; i <= 210; i++) {
            candidates.add(new Candidate__c(
                Name      = 'Stale Candidate ' + i,
                Email__c  = 'stale' + i + '@example.com',
                Phone__c  = '(555) 100-' + String.valueOf(1000 + i),
                Status__c = 'New'
            ));
        }

        insert candidates;

        // Step 2: move records that need a terminal status.
        // The trigger fires here and stamps Status_Changed_Date__c = today for each.
        List<Candidate__c> statusUpdates = new List<Candidate__c>();
        statusUpdates.add(new Candidate__c(Id = candidates[0].Id, Status__c = 'Rejected'));
        for (Integer i = 2; i < candidates.size(); i++) {
            String status = Math.mod(i, 2) == 0 ? 'Rejected' : 'Withdrawn';
            statusUpdates.add(new Candidate__c(Id = candidates[i].Id, Status__c = status));
        }
        update statusUpdates;

        // Step 3: backdate Status_Changed_Date__c for the 210 stale records.
        // Status__c is NOT changing in this update, so the trigger will not overwrite the date.
        List<Candidate__c> dateUpdates = new List<Candidate__c>();
        for (Integer i = 2; i < candidates.size(); i++) {
            dateUpdates.add(new Candidate__c(
                Id                     = candidates[i].Id,
                Status_Changed_Date__c = Date.today().addDays(-91)
            ));
        }
        update dateUpdates;
        // Fresh reject keeps Status_Changed_Date__c = today (stamped in step 2), so it won't be caught
    }

    // ─── positive: stale records are archived and PII is scrubbed ────────────

    @IsTest
    static void testBatchPositive() {
        Test.startTest();
        Database.executeBatch(new StaleCandidateCleanupBatch(), 200);
        Test.stopTest();

        List<Candidate__c> archived = [
            SELECT Id, Name, Email__c, Phone__c, Is_Archived__c
            FROM   Candidate__c
            WHERE  Is_Archived__c = TRUE
            AND    Name = 'Archived Candidate'
        ];

        System.assertEquals(210, archived.size(), 'All 210 stale candidates should be archived');

        for (Candidate__c c : archived) {
            System.assertEquals('Archived Candidate', c.Name,    'Name must be anonymised');
            System.assertEquals(null,                 c.Email__c, 'Email must be nulled (GDPR)');
            System.assertEquals(null,                 c.Phone__c, 'Phone must be nulled (GDPR)');
        }
    }

    // ─── negative: fresh and already-archived records are untouched ──────────

    @IsTest
    static void testBatchDoesNotArchiveFreshRecords() {
        Test.startTest();
        Database.executeBatch(new StaleCandidateCleanupBatch(), 200);
        Test.stopTest();

        // Fresh Reject was moved to Rejected today — within the 90-day window
        Candidate__c fresh = [
            SELECT Name, Email__c, Is_Archived__c
            FROM   Candidate__c
            WHERE  Name = 'Fresh Reject'
            LIMIT  1
        ];
        System.assertEquals(false,               fresh.Is_Archived__c, 'Fresh record must not be archived');
        System.assertEquals('fresh@example.com', fresh.Email__c,       'PII must be intact on fresh record');

        // Pre-archived record is excluded by the WHERE Is_Archived__c = FALSE clause
        Candidate__c preArchived = [
            SELECT Name, Is_Archived__c
            FROM   Candidate__c
            WHERE  Name = 'Already Archived'
            LIMIT  1
        ];
        System.assertEquals(true, preArchived.Is_Archived__c, 'Pre-archived record must remain archived');
    }

    // ─── bulk: verifies all 210 records process correctly across chunks ───────

    @IsTest
    static void testBatchBulk() {
        Test.startTest();
        // Batch size of 50 forces multiple execute() chunks across 210 records
        Database.executeBatch(new StaleCandidateCleanupBatch(), 50);
        Test.stopTest();

        Integer archivedByBatch = [
            SELECT COUNT()
            FROM   Candidate__c
            WHERE  Is_Archived__c = TRUE
            AND    Name = 'Archived Candidate'
        ];
        System.assertEquals(210, archivedByBatch, 'All 210 stale records must be archived across chunks');

        Integer unarchivedCount = [
            SELECT COUNT()
            FROM   Candidate__c
            WHERE  Is_Archived__c = FALSE
        ];
        // Only the Fresh Reject should remain unarchived; Already Archived was TRUE from setup
        System.assertEquals(1, unarchivedCount, 'Only the fresh candidate should remain unarchived');
    }

    // ─── scheduler: enqueues without exception ───────────────────────────────

    @IsTest
    static void testSchedulerEnqueuesJob() {
        Test.startTest();
        String jobId = System.schedule(
            'Test Stale Candidate Cleanup',
            '0 0 1 * * ?',
            new StaleCandidateCleanupScheduler()
        );
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduler must return a valid job ID');

        CronTrigger ct = [
            SELECT CronExpression, State
            FROM   CronTrigger
            WHERE  Id = :jobId
        ];
        System.assertEquals('0 0 1 * * ?', ct.CronExpression, 'CRON expression must match');
    }

    // ─── trigger handler: stampStatusChangeDate ──────────────────────────────

    @IsTest
    static void testStampStatusChangeDateOnInsert() {
        Candidate__c c = new Candidate__c(
            Name      = 'Trigger Test Insert',
            Email__c  = 'trigger.insert@example.com',
            Status__c = 'Rejected'
        );

        Test.startTest();
        insert c;
        Test.stopTest();

        Candidate__c result = [
            SELECT Status_Changed_Date__c FROM Candidate__c WHERE Id = :c.Id
        ];
        System.assertEquals(Date.today(), result.Status_Changed_Date__c,
            'Status_Changed_Date__c must be stamped on insert when status is terminal');
    }

    @IsTest
    static void testStampStatusChangeDateOnUpdate() {
        Candidate__c c = new Candidate__c(
            Name      = 'Trigger Test Update',
            Email__c  = 'trigger.update@example.com',
            Status__c = 'New'
        );
        insert c;

        Test.startTest();
        c.Status__c = 'Withdrawn';
        update c;
        Test.stopTest();

        Candidate__c result = [
            SELECT Status_Changed_Date__c FROM Candidate__c WHERE Id = :c.Id
        ];
        System.assertEquals(Date.today(), result.Status_Changed_Date__c,
            'Status_Changed_Date__c must be stamped when status transitions to a terminal value');
    }

    @IsTest
    static void testStampStatusChangeDateNotOverwrittenOnNonTerminalUpdate() {
        Candidate__c c = new Candidate__c(
            Name      = 'Trigger Test Non-Terminal',
            Email__c  = 'trigger.nonterminal@example.com',
            Status__c = 'New'
        );
        insert c;

        Test.startTest();
        c.Status__c = 'In Review';
        update c;
        Test.stopTest();

        Candidate__c result = [
            SELECT Status_Changed_Date__c FROM Candidate__c WHERE Id = :c.Id
        ];
        System.assertEquals(null, result.Status_Changed_Date__c,
            'Status_Changed_Date__c must not be set for non-terminal status values');
    }
}

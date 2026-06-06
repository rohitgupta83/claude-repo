@isTest
private class OfferApprovalQueueableTest {

    private static final String DEPT       = 'Engineering';
    private static final String CAND_EMAIL = 'john.doe@example.com';
    private static final String CAND_NAME  = 'John Doe';

    // ─── Shared test data ────────────────────────────────────────────────────────

    @TestSetup
    static void makeData() {
        Candidate__c cand = new Candidate__c(
            Name     = CAND_NAME,
            Email__c = CAND_EMAIL
        );
        insert cand;

        Job_Position__c jp = new Job_Position__c(
            Department__c = DEPT
        );
        insert jp;

        // Offer starts in Pending Approval so individual tests can transition it
        Offer__c offer = new Offer__c(
            Candidate__c    = cand.Id,
            Job_Position__c = jp.Id,
            Status__c       = 'Pending Approval',
            Start_Date__c   = Date.today().addDays(30)
        );
        insert offer;
    }

    // ─── Step 1: OfferApprovalQueueable ──────────────────────────────────────────

    @isTest
    static void testStep1_CreatesEmployee_positive() {
        Offer__c offer = [SELECT Id FROM Offer__c LIMIT 1];

        // Update inside startTest so only the trigger-enqueued job runs at stopTest.
        // Updating before startTest + a manual enqueueJob would create two jobs → two Employees.
        Test.startTest();
        offer.Status__c = 'Approved';
        update offer;
        Test.stopTest();

        List<Employee__c> emps = [
            SELECT Id, Name, Email__c, Status__c, Department__c, Start_Date__c
            FROM Employee__c
        ];
        System.assertEquals(1,           emps.size(),          'Expected 1 Employee record');
        System.assertEquals(CAND_NAME,   emps[0].Name,         'Name should mirror the Candidate');
        System.assertEquals(CAND_EMAIL,  emps[0].Email__c,     'Email should mirror the Candidate');
        System.assertEquals('Active',    emps[0].Status__c,    'Status should be Active');
        System.assertEquals(DEPT,        emps[0].Department__c,'Department should match the Job Position');
        System.assertNotEquals(null,     emps[0].Start_Date__c,'Start date should be copied from Offer');
    }

    @isTest
    static void testStep1_NoEmployee_whenNotApproved_negative() {
        // Offer stays in 'Pending Approval' — no Employee should be created
        Offer__c offer = [SELECT Id FROM Offer__c LIMIT 1];

        Test.startTest();
        System.enqueueJob(new OfferApprovalQueueable(new Set<Id>{ offer.Id }));
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Employee__c],
            'A non-approved offer must not create an Employee');
    }

    @isTest
    static void testStep1_EmptyIdSet_negative() {
        // Guard: passing an empty set should be a no-op
        Test.startTest();
        System.enqueueJob(new OfferApprovalQueueable(new Set<Id>()));
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Employee__c],
            'Empty Id set should create no Employees');
    }

    @isTest
    static void testStep1_Bulk_200Records() {
        Candidate__c cand  = [SELECT Id FROM Candidate__c LIMIT 1];
        Job_Position__c jp = [SELECT Id FROM Job_Position__c LIMIT 1];

        List<Offer__c> offers = new List<Offer__c>();
        for (Integer i = 0; i < 200; i++) {
            offers.add(new Offer__c(
                Candidate__c    = cand.Id,
                Job_Position__c = jp.Id,
                Status__c       = 'Approved',
                Start_Date__c   = Date.today().addDays(30)
            ));
        }
        insert offers;

        // keySet() gives us the 200 Ids without a second loop
        Set<Id> offerIds = new Map<Id, Offer__c>(offers).keySet();

        Test.startTest();
        System.enqueueJob(new OfferApprovalQueueable(offerIds));
        Test.stopTest();

        System.assertEquals(200, [SELECT COUNT() FROM Employee__c],
            'Bulk run should create one Employee per approved Offer');
    }

    // ─── Step 2: SendWelcomeEmailQueueable ───────────────────────────────────────

    @isTest
    static void testStep2_SendsWelcomeEmail_positive() {
        Employee__c emp = insertEmployee(CAND_NAME, CAND_EMAIL);

        // No startTest/stopTest wrapper: execute() is synchronous and has no chaining
        // (guarded by Test.isRunningTest()). Keeping everything in one limits scope
        // ensures Limits.getEmailInvocations() reflects the sendEmail call.
        new SendWelcomeEmailQueueable(new Set<Id>{ emp.Id }).execute(null);

        System.assert(
            Limits.getEmailInvocations() > 0,
            'Expected at least one email invocation for an employee with a valid email'
        );
    }

    @isTest
    static void testStep2_SkipsEmail_whenNoEmailAddress_negative() {
        // Employees without Email__c are filtered by the SOQL; no sendEmail call expected
        Employee__c emp = insertEmployee('No Email Employee', null);

        new SendWelcomeEmailQueueable(new Set<Id>{ emp.Id }).execute(null);

        System.assertEquals(0, Limits.getEmailInvocations(),
            'No email should be sent for an employee with no email address');
    }

    // ─── Step 3: NotifyOnboardingQueueable ───────────────────────────────────────

    @isTest
    static void testStep3_CreatesOnboardingTask_positive() {
        Employee__c emp = insertEmployee('Jane Smith', 'jane.smith@example.com');

        Test.startTest();
        System.enqueueJob(new NotifyOnboardingQueueable(new Set<Id>{ emp.Id }));
        Test.stopTest();

        List<Task> tasks = [
            SELECT Subject, Priority, Status, ActivityDate
            FROM Task
            WHERE Subject LIKE 'Onboarding:%'
        ];
        System.assertEquals(1,             tasks.size(),         'Expected exactly one onboarding Task');
        System.assertEquals('High',        tasks[0].Priority,    'Task priority must be High');
        System.assertEquals('Not Started', tasks[0].Status,      'Task status must be Not Started');
        System.assert(tasks[0].Subject.contains('Jane Smith'),   'Task subject must include the employee name');
        System.assertNotEquals(null,       tasks[0].ActivityDate,'Task must have a due date');
    }

    @isTest
    static void testStep3_EmptyIdSet_negative() {
        Test.startTest();
        System.enqueueJob(new NotifyOnboardingQueueable(new Set<Id>()));
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Task WHERE Subject LIKE 'Onboarding:%'],
            'Empty Id set should create no Tasks');
    }

    @isTest
    static void testStep3_Bulk_200Records() {
        Candidate__c cand = [SELECT Id FROM Candidate__c LIMIT 1];
        Offer__c offer    = [SELECT Id FROM Offer__c LIMIT 1];

        List<Employee__c> emps = new List<Employee__c>();
        for (Integer i = 0; i < 200; i++) {
            emps.add(new Employee__c(
                Name          = 'Employee ' + i,
                Candidate__c  = cand.Id,
                Offer__c      = offer.Id,
                Email__c      = 'emp' + i + '@example.com',
                Status__c     = 'Active',
                Department__c = DEPT,
                Start_Date__c = Date.today().addDays(30)
            ));
        }
        insert emps;

        Set<Id> empIds = new Map<Id, Employee__c>(emps).keySet();

        Test.startTest();
        System.enqueueJob(new NotifyOnboardingQueueable(empIds));
        Test.stopTest();

        System.assertEquals(200, [SELECT COUNT() FROM Task WHERE Subject LIKE 'Onboarding:%'],
            'Bulk run should create one Task per Employee');
    }

    // ─── Trigger: OfferTrigger ────────────────────────────────────────────────────

    @isTest
    static void testTrigger_EnqueuesJob_onApprovalTransition() {
        Offer__c offer = [SELECT Id, Status__c FROM Offer__c LIMIT 1];

        Integer jobsBefore = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];

        Test.startTest();
        offer.Status__c = 'Approved';
        update offer;
        Test.stopTest();

        Integer jobsAfter = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
        System.assert(jobsAfter > jobsBefore,
            'Transitioning an Offer Status to Approved must enqueue a Queueable job');
    }

    @isTest
    static void testTrigger_NoJob_whenStatusUnchanged() {
        // Non-status field update should not enqueue anything
        Offer__c offer = [SELECT Id, Status__c, Start_Date__c FROM Offer__c LIMIT 1];

        Integer jobsBefore = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];

        Test.startTest();
        offer.Start_Date__c = Date.today().addDays(60);
        update offer;
        Test.stopTest();

        Integer jobsAfter = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
        System.assertEquals(jobsBefore, jobsAfter,
            'A non-status-change update must not enqueue a Queueable job');
    }

    @isTest
    static void testTrigger_NoJob_whenAlreadyApproved() {
        // Re-saving an already-Approved offer must not double-enqueue
        Offer__c offer = [SELECT Id, Status__c FROM Offer__c LIMIT 1];
        offer.Status__c = 'Approved';
        update offer; // first transition — outside startTest so we can measure baseline

        Integer jobsBefore = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];

        Test.startTest();
        offer.Start_Date__c = Date.today().addDays(45); // touch without changing Status
        update offer;
        Test.stopTest();

        Integer jobsAfter = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
        System.assertEquals(jobsBefore, jobsAfter,
            'Re-saving an already-Approved Offer must not enqueue a second job');
    }

    // ─── Private helper ──────────────────────────────────────────────────────────

    private static Employee__c insertEmployee(String name, String email) {
        Candidate__c cand = [SELECT Id FROM Candidate__c LIMIT 1];
        Offer__c offer    = [SELECT Id FROM Offer__c LIMIT 1];
        Employee__c emp   = new Employee__c(
            Name          = name,
            Candidate__c  = cand.Id,
            Offer__c      = offer.Id,
            Email__c      = email,
            Status__c     = 'Active',
            Department__c = DEPT,
            Start_Date__c = Date.today().addDays(30)
        );
        insert emp;
        return emp;
    }
}

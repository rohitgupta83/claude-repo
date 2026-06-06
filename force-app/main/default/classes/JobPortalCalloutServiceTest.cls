@IsTest
private class JobPortalCalloutServiceTest {

    // ─── HTTP mock implementations ───────────────────────────────────────────

    // Returns HTTP 200; counts how many times the endpoint was hit.
    private class SuccessMock implements HttpCalloutMock {
        public Integer callCount = 0;
        public HttpResponse respond(HttpRequest req) {
            callCount++;
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"accepted"}');
            return res;
        }
    }

    // Returns HTTP 500 to exercise error-logging path.
    private class ErrorMock implements HttpCalloutMock {
        public Integer callCount = 0;
        public HttpResponse respond(HttpRequest req) {
            callCount++;
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"error":"Internal Server Error"}');
            return res;
        }
    }

    // ─── shared test data ────────────────────────────────────────────────────

    @TestSetup
    static void makeData() {
        List<Job_Position__c> positions = new List<Job_Position__c>();
        for (Integer i = 0; i < 5; i++) {
            positions.add(new Job_Position__c(Department__c = 'Engineering'));
        }
        // @TestSetup DML happens outside Test.startTest(), so the after-insert
        // trigger fires here — SuccessMock is not yet registered, but the
        // @future method has no callout target in this context and will simply
        // fail silently (no assertion impact). To avoid a callout error during
        // setup, mock registration must happen inside each test method.
        Test.setMock(HttpCalloutMock.class, new SuccessMock());
        insert positions;
    }

    // ─── positive: 200 response, no exception propagated ────────────────────

    @IsTest
    static void testPublishSuccess() {
        Job_Position__c jp = [SELECT Id FROM Job_Position__c LIMIT 1];
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        JobPortalCalloutService.publishJobPositions(new List<Id>{ jp.Id });
        Test.stopTest();

        System.assertEquals(1, mock.callCount, 'Exactly one HTTP POST should be sent');
    }

    // ─── negative: 500 response is logged; no exception escapes ─────────────

    @IsTest
    static void testPublishHttpError() {
        Job_Position__c jp = [SELECT Id FROM Job_Position__c LIMIT 1];
        ErrorMock mock = new ErrorMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        JobPortalCalloutService.publishJobPositions(new List<Id>{ jp.Id });
        Test.stopTest();

        // If an unhandled exception escaped, the test would have already failed.
        System.assertEquals(1, mock.callCount, 'HTTP error response must still reach the endpoint once');
    }

    // ─── bulk: 200 positions travel in a single POST ─────────────────────────

    @IsTest
    static void testPublishBulk() {
        List<Job_Position__c> bulkPositions = new List<Job_Position__c>();
        for (Integer i = 0; i < 200; i++) {
            bulkPositions.add(new Job_Position__c(Department__c = 'Sales'));
        }
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);
        insert bulkPositions;

        List<Id> ids = new List<Id>();
        for (Job_Position__c jp : bulkPositions) {
            ids.add(jp.Id);
        }

        Test.startTest();
        JobPortalCalloutService.publishJobPositions(ids);
        Test.stopTest();

        // Single bulk POST — exactly one callout regardless of record count.
        System.assertEquals(1, mock.callCount, 'All 200 positions must be sent in a single HTTP request');
    }

    // ─── trigger: insert fires callout ───────────────────────────────────────

    @IsTest
    static void testTriggerFiresOnInsert() {
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        insert new Job_Position__c(Department__c = 'HR');
        Test.stopTest();

        System.assertEquals(1, mock.callCount, 'Insert must trigger one Job Portal callout');
    }

    // ─── trigger: update fires callout only when Department__c changes ───────

    @IsTest
    static void testTriggerFiresOnDepartmentChange() {
        Job_Position__c jp = [SELECT Id, Department__c FROM Job_Position__c LIMIT 1];
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        jp.Department__c = 'Legal';
        update jp;
        Test.stopTest();

        System.assertEquals(1, mock.callCount, 'Department change must trigger one callout');
        System.assertEquals(
            'Legal',
            [SELECT Department__c FROM Job_Position__c WHERE Id = :jp.Id].Department__c,
            'Department must be persisted'
        );
    }

    // ─── trigger: no callout when nothing meaningful changes ─────────────────

    @IsTest
    static void testTriggerSkipsCalloutWhenDepartmentUnchanged() {
        Job_Position__c jp = [SELECT Id FROM Job_Position__c LIMIT 1];
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        // Update the same record with no field changes — trigger still fires
        // but the Department__c guard prevents enqueuing a callout.
        update jp;
        Test.stopTest();

        System.assertEquals(0, mock.callCount, 'No callout when department is unchanged');
    }

    // ─── service: empty list returns early, no callout ───────────────────────

    @IsTest
    static void testPublishEmptyList() {
        SuccessMock mock = new SuccessMock();
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        JobPortalCalloutService.publishJobPositions(new List<Id>());
        Test.stopTest();

        System.assertEquals(0, mock.callCount, 'Empty Id list must not trigger a callout');
    }

    // ─── buildPayload: JSON structure is well-formed ──────────────────────────

    @IsTest
    static void testBuildPayload() {
        List<Job_Position__c> positions = [
            SELECT Id, Name, Department__c
            FROM   Job_Position__c
            LIMIT  2
        ];

        String payload = JobPortalCalloutService.buildPayload(positions);

        System.assertNotEquals(null, payload,          'Payload must not be null');
        System.assert(payload.startsWith('['),          'Payload must be a JSON array');
        System.assert(payload.contains('"referenceId"'), 'Payload must include referenceId');
        System.assert(payload.contains('"title"'),      'Payload must include title');
        System.assert(payload.contains('"department"'), 'Payload must include department');
    }
}

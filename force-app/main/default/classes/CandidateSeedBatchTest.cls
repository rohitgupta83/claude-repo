@IsTest
private class CandidateSeedBatchTest {

    // ─── Positive: full 350-record run ───────────────────────────────────────

    @IsTest
    static void execute_default350_allRecordsCreated() {
        Test.startTest();
        // Batch size must match total so only one execute chunk fires in test context
        Database.executeBatch(new CandidateSeedBatch(), 350);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Candidate__c];
        System.assertEquals(350, count, 'Default run should create 350 candidates');
    }

    // ─── Positive: custom count constructor ──────────────────────────────────

    @IsTest
    static void execute_customCount_createsCorrectTotal() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(10), 10);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Candidate__c];
        System.assertEquals(10, count, 'Constructor override should create exactly 10 records');
    }

    // ─── Positive: trigger fires — score and priority populated ──────────────

    @IsTest
    static void execute_triggerFires_scoreAndPrioritySet() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(12), 12);
        Test.stopTest();

        List<Candidate__c> results = [
            SELECT Candidate_Score__c, Priority__c
            FROM Candidate__c
        ];
        System.assertEquals(12, results.size(), 'Should have 12 records');
        for (Candidate__c c : results) {
            System.assertNotEquals(null, c.Candidate_Score__c, 'Trigger should have set Candidate_Score__c');
            System.assertNotEquals(null, c.Priority__c,        'Trigger should have set Priority__c');
        }
    }

    // ─── Positive: all 6 source values present ───────────────────────────────

    @IsTest
    static void execute_6Records_allSourceValuesPresent() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(6), 6);
        Test.stopTest();

        Set<String> sources = new Set<String>();
        for (Candidate__c c : [SELECT Source__c FROM Candidate__c]) {
            sources.add(c.Source__c);
        }
        System.assertEquals(6, sources.size(), 'All 6 source picklist values should appear');
    }

    // ─── Positive: all required fields populated ─────────────────────────────

    @IsTest
    static void execute_requiredFieldsPopulated() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(5), 5);
        Test.stopTest();

        List<Candidate__c> results = [
            SELECT Name, Email__c, Phone__c, Experience__c, Source__c
            FROM Candidate__c
        ];
        System.assertEquals(5, results.size(), 'Should have 5 records');
        for (Candidate__c c : results) {
            System.assertNotEquals(null, c.Name,          'Name must be set');
            System.assertNotEquals(null, c.Email__c,      'Email must be set');
            System.assertNotEquals(null, c.Phone__c,      'Phone must be set');
            System.assertNotEquals(null, c.Experience__c, 'Experience must be set');
            System.assertNotEquals(null, c.Source__c,     'Source must be set');
        }
    }

    // ─── Positive: email format is valid (contains @ and domain) ─────────────

    @IsTest
    static void execute_emailFormat_isValid() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(6), 6);
        Test.stopTest();

        List<Candidate__c> results = [SELECT Email__c FROM Candidate__c];
        for (Candidate__c c : results) {
            System.assert(c.Email__c.contains('@'), 'Email should contain @: ' + c.Email__c);
            System.assert(c.Email__c.contains('.'),  'Email should contain a domain dot: ' + c.Email__c);
        }
    }

    // ─── Bulk: 200+ records ───────────────────────────────────────────────────

    @IsTest
    static void execute_bulk200_allInserted() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(200), 200);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Candidate__c];
        System.assertEquals(200, count, 'Bulk run should insert 200 candidates');
    }

    @IsTest
    static void execute_bulk200_experienceSpread() {
        Test.startTest();
        Database.executeBatch(new CandidateSeedBatch(200), 200);
        Test.stopTest();

        // Experience pool has 15 values — all should appear across 200 records
        Set<Decimal> experiences = new Set<Decimal>();
        for (Candidate__c c : [SELECT Experience__c FROM Candidate__c]) {
            experiences.add(c.Experience__c);
        }
        System.assert(experiences.size() >= 10, 'At least 10 distinct experience values should appear across 200 records');
    }
}

@IsTest
private class CandidateTriggerHandlerTest {
    // ─── Test Setup ───────────────────────────────────────────────────────────

    @TestSetup
    static void makeData() {
        Candidate__c base = new Candidate__c(
            Name = 'Base Candidate',
            Email__c = 'base@test.com',
            Experience__c = 4,
            Source__c = 'LinkedIn'
        );
        insert base;
    }

    // ─── Helpers ──────────────────────────────────────────────────────────────

    private static Candidate__c fetchCandidate(Id candidateId) {
        return [
            SELECT Candidate_Score__c, Priority__c
            FROM Candidate__c
            WHERE Id = :candidateId
            LIMIT 1
        ];
    }

    // ─── Insert: Score & Priority calculated on creation ─────────────────────

    @IsTest
    static void insert_referralSenior_highPriority() {
        Candidate__c c = new Candidate__c(
            Name = 'Senior Referral',
            Email__c = 'senior.referral@test.com',
            Experience__c = 10,
            Source__c = 'Referral'
        );

        Test.startTest();
        insert c;
        Test.stopTest();

        Candidate__c result = fetchCandidate(c.Id);
        // Experience 10+ = 60pts, Referral = 40pts → total 100
        System.assertEquals(100, result.Candidate_Score__c, 'Score should be 100');
        System.assertEquals('High', result.Priority__c, 'Priority should be High');
    }

    @IsTest
    static void insert_linkedInMidLevel_mediumPriority() {
        Candidate__c c = new Candidate__c(
            Name = 'Mid LinkedIn',
            Email__c = 'mid.linkedin@test.com',
            Experience__c = 4,
            Source__c = 'LinkedIn'
        );

        Test.startTest();
        insert c;
        Test.stopTest();

        Candidate__c result = fetchCandidate(c.Id);
        // Experience 3-5 = 30pts, LinkedIn = 30pts → total 60
        System.assertEquals(60, result.Candidate_Score__c, 'Score should be 60');
        System.assertEquals('Medium', result.Priority__c, 'Priority should be Medium');
    }

    @IsTest
    static void insert_noExperienceOtherSource_lowPriority() {
        Candidate__c c = new Candidate__c(
            Name = 'Fresh Graduate',
            Email__c = 'fresh.grad@test.com',
            Experience__c = 0,
            Source__c = 'Other'
        );

        Test.startTest();
        insert c;
        Test.stopTest();

        Candidate__c result = fetchCandidate(c.Id);
        // Experience 0 = 0pts, Other = 5pts → total 5
        System.assertEquals(5, result.Candidate_Score__c, 'Score should be 5');
        System.assertEquals('Low', result.Priority__c, 'Priority should be Low');
    }

    @IsTest
    static void insert_nullExperienceAndSource_defaultsToLow() {
        Candidate__c c = new Candidate__c(Name = 'Minimal Candidate', Email__c = 'minimal@test.com');

        Test.startTest();
        insert c;
        Test.stopTest();

        Candidate__c result = fetchCandidate(c.Id);
        // null Experience = 0pts, null Source = 5pts → total 5
        System.assertEquals(5, result.Candidate_Score__c, 'Null fields should yield score 5');
        System.assertEquals('Low', result.Priority__c, 'Null fields should yield Low priority');
    }

    // ─── Insert: Experience boundary checks ───────────────────────────────────

    @IsTest
    static void insert_experience1Year_15Points() {
        Candidate__c c = new Candidate__c(Name = 'Junior', Email__c = 'junior1@test.com', Experience__c = 1, Source__c = null);
        insert c;
        System.assertEquals(15 + 5, fetchCandidate(c.Id).Candidate_Score__c, '1yr exp = 15pts');
    }

    @IsTest
    static void insert_experience2Years_15Points() {
        Candidate__c c = new Candidate__c(Name = 'Junior2', Email__c = 'junior2@test.com', Experience__c = 2, Source__c = null);
        insert c;
        System.assertEquals(15 + 5, fetchCandidate(c.Id).Candidate_Score__c, '2yr exp = 15pts');
    }

    @IsTest
    static void insert_experience3Years_30Points() {
        Candidate__c c = new Candidate__c(Name = 'Mid1', Email__c = 'mid1@test.com', Experience__c = 3, Source__c = null);
        insert c;
        System.assertEquals(30 + 5, fetchCandidate(c.Id).Candidate_Score__c, '3yr exp = 30pts');
    }

    @IsTest
    static void insert_experience6Years_45Points() {
        Candidate__c c = new Candidate__c(Name = 'Senior1', Email__c = 'senior1@test.com', Experience__c = 6, Source__c = null);
        insert c;
        System.assertEquals(45 + 5, fetchCandidate(c.Id).Candidate_Score__c, '6yr exp = 45pts');
    }

    // ─── Insert: Source boundary checks ───────────────────────────────────────

    @IsTest
    static void insert_allSourceValues_correctPoints() {
        Map<String, Decimal> expectedPoints = new Map<String, Decimal>{
            'Referral'           => 40,
            'LinkedIn'           => 30,
            'Job Board'          => 20,
            'Career Fair'        => 15,
            'Direct Application' => 10,
            'Other'              => 5
        };

        List<Candidate__c> candidates = new List<Candidate__c>();
        Integer idx = 0;
        for (String src : expectedPoints.keySet()) {
            candidates.add(new Candidate__c(
                Name = 'Source Test ' + src,
                Email__c = 'source' + idx++ + '@test.com',
                Source__c = src,
                Experience__c = 0
            ));
        }

        Test.startTest();
        insert candidates;
        Test.stopTest();

        List<Candidate__c> results = [
            SELECT Name, Source__c, Candidate_Score__c
            FROM Candidate__c
            WHERE Name LIKE 'Source Test%'
        ];

        for (Candidate__c r : results) {
            String src = r.Source__c;
            Decimal expected = expectedPoints.get(src);
            System.assertEquals(expected, r.Candidate_Score__c, 'Source ' + src + ' should give ' + expected + ' pts');
        }
    }

    // ─── Update: Recalculate when Experience changes ──────────────────────────

    @IsTest
    static void update_experienceChange_recalculatesScore() {
        Candidate__c base = [SELECT Id, Candidate_Score__c FROM Candidate__c WHERE Name = 'Base Candidate' LIMIT 1];
        Decimal originalScore = base.Candidate_Score__c;

        Test.startTest();
        base.Experience__c = 10;
        update base;
        Test.stopTest();

        Candidate__c result = fetchCandidate(base.Id);
        // Experience 10+ = 60pts, LinkedIn = 30pts → 90
        System.assertEquals(90, result.Candidate_Score__c, 'Score should recalculate to 90 after experience update');
        System.assertEquals('High', result.Priority__c, 'Priority should be High after experience update');
        System.assertNotEquals(originalScore, result.Candidate_Score__c, 'Score should have changed');
    }

    @IsTest
    static void update_sourceChange_recalculatesScore() {
        Candidate__c base = [SELECT Id FROM Candidate__c WHERE Name = 'Base Candidate' LIMIT 1];

        Test.startTest();
        base.Source__c = 'Referral';
        update base;
        Test.stopTest();

        Candidate__c result = fetchCandidate(base.Id);
        // Experience 3-5 = 30pts, Referral = 40pts → 70
        System.assertEquals(70, result.Candidate_Score__c, 'Score should recalculate to 70 after source update');
        System.assertEquals('Medium', result.Priority__c, 'Priority should be Medium (70 < 80)');
    }

    // ─── Update: No recalculation when unrelated field changes ───────────────

    @IsTest
    static void update_unrelatedFieldChange_scoreUnchanged() {
        Candidate__c base = [SELECT Id, Candidate_Score__c FROM Candidate__c WHERE Name = 'Base Candidate' LIMIT 1];
        Decimal scoreBeforeUpdate = base.Candidate_Score__c;

        Test.startTest();
        base.Phone__c = '555-0100';
        update base;
        Test.stopTest();

        Candidate__c result = fetchCandidate(base.Id);
        System.assertEquals(scoreBeforeUpdate, result.Candidate_Score__c, 'Score should not change when only Phone changes');
    }

    // ─── Priority threshold boundary tests ────────────────────────────────────

    @IsTest
    static void insert_score80_exactHighThreshold() {
        // Experience 10+ (60) + Job Board (20) = 80 → exact High threshold
        Candidate__c c = new Candidate__c(Name = 'Exact High', Email__c = 'exacthigh@test.com', Experience__c = 10, Source__c = 'Job Board');
        insert c;
        Candidate__c result = fetchCandidate(c.Id);
        System.assertEquals(80, result.Candidate_Score__c, 'Score should be 80');
        System.assertEquals('High', result.Priority__c, 'Score 80 should be High');
    }

    @IsTest
    static void insert_score75_justBelowHigh() {
        // Experience 10+ (60) + Career Fair (15) = 75 → Medium
        Candidate__c c = new Candidate__c(Name = 'Just Below High', Email__c = 'belowhi@test.com', Experience__c = 10, Source__c = 'Career Fair');
        insert c;
        Candidate__c result = fetchCandidate(c.Id);
        System.assertEquals(75, result.Candidate_Score__c, 'Score should be 75');
        System.assertEquals('Medium', result.Priority__c, 'Score 75 should be Medium');
    }

    @IsTest
    static void insert_score50_exactMediumThreshold() {
        // Experience 3-5 (30) + Job Board (20) = 50 → exact Medium threshold
        Candidate__c c = new Candidate__c(Name = 'Exact Medium', Email__c = 'exactmed@test.com', Experience__c = 5, Source__c = 'Job Board');
        insert c;
        Candidate__c result = fetchCandidate(c.Id);
        System.assertEquals(50, result.Candidate_Score__c, 'Score should be 50');
        System.assertEquals('Medium', result.Priority__c, 'Score 50 should be Medium');
    }

    @IsTest
    static void insert_score45_justBelowMedium() {
        // Experience 3-5 (30) + Career Fair (15) = 45 → Low
        Candidate__c c = new Candidate__c(Name = 'Just Below Medium', Email__c = 'belowmed@test.com', Experience__c = 5, Source__c = 'Career Fair');
        insert c;
        Candidate__c result = fetchCandidate(c.Id);
        System.assertEquals(45, result.Candidate_Score__c, 'Score should be 45');
        System.assertEquals('Low', result.Priority__c, 'Score 45 should be Low');
    }

    // ─── Bulk test: 200 records ───────────────────────────────────────────────

    @IsTest
    static void bulk_insert200Candidates_allScoredCorrectly() {
        List<Candidate__c> candidates = new List<Candidate__c>();
        for (Integer i = 0; i < 200; i++) {
            candidates.add(new Candidate__c(
                Name = 'Bulk Candidate ' + i,
                Email__c = 'bulkins' + i + '@test.com',
                Experience__c = 10,
                Source__c = 'Referral'
            ));
        }

        Test.startTest();
        insert candidates;
        Test.stopTest();

        List<Candidate__c> results = [
            SELECT Candidate_Score__c, Priority__c
            FROM Candidate__c
            WHERE Name LIKE 'Bulk Candidate%'
        ];

        System.assertEquals(200, results.size(), 'All 200 records should be inserted');
        for (Candidate__c r : results) {
            System.assertEquals(100, r.Candidate_Score__c, 'Each bulk record should score 100');
            System.assertEquals('High', r.Priority__c, 'Each bulk record should be High priority');
        }
    }

    @IsTest
    static void bulk_update200Candidates_allRecalculated() {
        List<Candidate__c> seedRecords = new List<Candidate__c>();
        for (Integer i = 0; i < 200; i++) {
            seedRecords.add(new Candidate__c(
                Name = 'Update Bulk ' + i,
                Email__c = 'bulkupd' + i + '@test.com',
                Experience__c = 1,
                Source__c = 'Other'
            ));
        }
        insert seedRecords;

        List<Candidate__c> toUpdate = [SELECT Id, Experience__c, Source__c FROM Candidate__c WHERE Name LIKE 'Update Bulk%'];
        for (Candidate__c c : toUpdate) {
            c.Experience__c = 10;
            c.Source__c = 'Referral';
        }

        Test.startTest();
        update toUpdate;
        Test.stopTest();

        List<Candidate__c> results = [
            SELECT Candidate_Score__c, Priority__c
            FROM Candidate__c
            WHERE Name LIKE 'Update Bulk%'
        ];

        System.assertEquals(200, results.size(), 'All 200 update records should exist');
        for (Candidate__c r : results) {
            System.assertEquals(100, r.Candidate_Score__c, 'Bulk updated record should score 100');
            System.assertEquals('High', r.Priority__c, 'Bulk updated record should be High');
        }
    }
}

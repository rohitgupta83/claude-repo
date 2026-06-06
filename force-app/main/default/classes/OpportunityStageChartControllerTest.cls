@IsTest
private class OpportunityStageChartControllerTest {

    @TestSetup
    static void makeData() {
        List<Opportunity> opps = new List<Opportunity>();

        for (Integer i = 0; i < 3; i++) {
            opps.add(new Opportunity(
                Name = 'Prospecting Opp ' + i,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30),
                Amount = 10000 * (i + 1)
            ));
        }

        for (Integer i = 0; i < 2; i++) {
            opps.add(new Opportunity(
                Name = 'Qualification Opp ' + i,
                StageName = 'Qualification',
                CloseDate = Date.today().addDays(60),
                Amount = 25000 * (i + 1)
            ));
        }

        opps.add(new Opportunity(
            Name = 'Closed Won Opp',
            StageName = 'Closed Won',
            CloseDate = Date.today().addDays(-1),
            Amount = 100000
        ));

        insert opps;
    }

    @IsTest
    static void testGetOpportunitiesByStage_returnsGroupedData() {
        Test.startTest();
        List<Map<String, Object>> results = OpportunityStageChartController.getOpportunitiesByStage();
        Test.stopTest();

        Assert.isTrue(results.size() >= 3, 'Expected at least 3 stages');

        Map<String, Map<String, Object>> byStage = new Map<String, Map<String, Object>>();
        for (Map<String, Object> row : results) {
            byStage.put((String) row.get('stageName'), row);
        }

        Assert.isTrue(byStage.containsKey('Prospecting'), 'Prospecting stage missing');
        Assert.areEqual(3, byStage.get('Prospecting').get('count'), 'Prospecting count should be 3');
        Assert.areEqual(60000, byStage.get('Prospecting').get('totalAmount'), 'Prospecting amount should be 60000');

        Assert.isTrue(byStage.containsKey('Qualification'), 'Qualification stage missing');
        Assert.areEqual(2, byStage.get('Qualification').get('count'), 'Qualification count should be 2');
        Assert.areEqual(75000, byStage.get('Qualification').get('totalAmount'), 'Qualification amount should be 75000');

        Assert.isTrue(byStage.containsKey('Closed Won'), 'Closed Won stage missing');
        Assert.areEqual(1, byStage.get('Closed Won').get('count'), 'Closed Won count should be 1');
        Assert.areEqual(100000, byStage.get('Closed Won').get('totalAmount'), 'Closed Won amount should be 100000');
    }

    @IsTest
    static void testGetOpportunitiesByStage_nullAmountNormalisedToZero() {
        insert new Opportunity(
            Name = 'No Amount Opp',
            StageName = 'Needs Analysis',
            CloseDate = Date.today().addDays(45),
            Amount = null
        );

        Test.startTest();
        List<Map<String, Object>> results = OpportunityStageChartController.getOpportunitiesByStage();
        Test.stopTest();

        for (Map<String, Object> row : results) {
            if (row.get('stageName') == 'Needs Analysis') {
                Assert.areEqual(0, row.get('totalAmount'), 'Null amount should be normalised to 0');
                Assert.areEqual(1, row.get('count'), 'Count should be 1');
            }
        }
    }

    @IsTest
    static void testGetOpportunitiesByStage_emptyReturnsEmptyList() {
        List<Opportunity> toDelete = [SELECT Id FROM Opportunity];
        delete toDelete;

        Test.startTest();
        List<Map<String, Object>> results = OpportunityStageChartController.getOpportunitiesByStage();
        Test.stopTest();

        Assert.areEqual(0, results.size(), 'Empty org should return empty list');
    }

    @IsTest
    static void testGetOpportunitiesByStage_bulkData() {
        List<Opportunity> oppsToInsert = new List<Opportunity>();
        for (Integer i = 0; i < 40; i++) {
            oppsToInsert.add(new Opportunity(Name = 'Bulk A' + i, StageName = 'Prospecting', CloseDate = Date.today().addDays(30), Amount = 1000));
            oppsToInsert.add(new Opportunity(Name = 'Bulk B' + i, StageName = 'Qualification', CloseDate = Date.today().addDays(30), Amount = 2000));
            oppsToInsert.add(new Opportunity(Name = 'Bulk C' + i, StageName = 'Needs Analysis', CloseDate = Date.today().addDays(30), Amount = 3000));
            oppsToInsert.add(new Opportunity(Name = 'Bulk D' + i, StageName = 'Value Proposition', CloseDate = Date.today().addDays(30), Amount = 4000));
            oppsToInsert.add(new Opportunity(Name = 'Bulk E' + i, StageName = 'Closed Won', CloseDate = Date.today().addDays(30), Amount = 5000));
        }
        insert oppsToInsert;

        Test.startTest();
        List<Map<String, Object>> results = OpportunityStageChartController.getOpportunitiesByStage();
        Test.stopTest();

        Assert.isTrue(results.size() > 0, 'Should return results for bulk data');
        for (Map<String, Object> row : results) {
            Assert.isNotNull(row.get('stageName'), 'Stage name should not be null');
            Assert.isTrue((Integer) row.get('count') > 0, 'Count should be positive');
        }
    }

    @IsTest
    static void testGetOpportunitiesByStage_allRowsHaveRequiredFields() {
        Test.startTest();
        List<Map<String, Object>> results = OpportunityStageChartController.getOpportunitiesByStage();
        Test.stopTest();

        Assert.isTrue(results.size() > 0, 'Should return at least one row');
        for (Map<String, Object> row : results) {
            Assert.isNotNull(row.get('stageName'), 'stageName must not be null');
            Assert.isNotNull(row.get('count'), 'count must not be null');
            Assert.isNotNull(row.get('totalAmount'), 'totalAmount must not be null');
            Assert.isTrue((Integer) row.get('count') > 0, 'count must be positive');
            Assert.isTrue((Decimal) row.get('totalAmount') >= 0, 'totalAmount must be non-negative');
        }
    }
}

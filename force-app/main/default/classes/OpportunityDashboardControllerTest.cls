@isTest
private class OpportunityDashboardControllerTest {

    @TestSetup
    static void makeData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        List<Opportunity> opps = new List<Opportunity>();

        // Two open opportunities
        opps.add(new Opportunity(
            Name        = 'Open Opp 1',
            StageName   = 'Prospecting',
            CloseDate   = Date.today().addDays(30),
            Amount      = 10000,
            AccountId   = acc.Id
        ));
        opps.add(new Opportunity(
            Name        = 'Open Opp 2',
            StageName   = 'Proposal/Price Quote',
            CloseDate   = Date.today().addDays(60),
            Amount      = 25000,
            AccountId   = acc.Id
        ));

        // One closed won opportunity
        opps.add(new Opportunity(
            Name        = 'Closed Won Opp',
            StageName   = 'Closed Won',
            CloseDate   = Date.today().addDays(-10),
            Amount      = 50000,
            AccountId   = acc.Id
        ));

        insert opps;
    }

    @isTest
    static void testGetOpportunities_open_returnsOpenRecords() {
        Test.startTest();
        List<Opportunity> results = OpportunityDashboardController.getOpportunities('Open');
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Expected at least one open opportunity');
        for (Opportunity o : results) {
            System.assertEquals(false, o.IsClosed, 'All returned records should be open');
        }
    }

    @isTest
    static void testGetOpportunities_closedWon_returnsClosedWonRecords() {
        Test.startTest();
        List<Opportunity> results = OpportunityDashboardController.getOpportunities('ClosedWon');
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Expected at least one Closed Won opportunity');
        for (Opportunity o : results) {
            System.assertEquals('Closed Won', o.StageName, 'All records should have Closed Won stage');
        }
    }

    @isTest
    static void testGetOpportunities_nullFilter_defaultsToOpen() {
        Test.startTest();
        List<Opportunity> results = OpportunityDashboardController.getOpportunities(null);
        Test.stopTest();

        // Null / unknown filter defaults to open — should return no Closed Won records
        for (Opportunity o : results) {
            System.assertNotEquals('Closed Won', o.StageName, 'Null filter should not return Closed Won records');
        }
    }

    @isTest
    static void testGetOpportunities_unknownFilter_defaultsToOpen() {
        Test.startTest();
        List<Opportunity> results = OpportunityDashboardController.getOpportunities('Unknown');
        Test.stopTest();

        for (Opportunity o : results) {
            System.assertEquals(false, o.IsClosed, 'Unknown filter should fall back to open opportunities');
        }
    }
}

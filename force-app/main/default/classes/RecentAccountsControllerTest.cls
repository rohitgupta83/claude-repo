@isTest
private class RecentAccountsControllerTest {

    @TestSetup
    static void makeData() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 1; i <= 15; i++) {
            accounts.add(new Account(
                Name        = 'Test Account ' + i,
                Industry    = 'Technology',
                Phone       = '415-555-' + String.valueOf(1000 + i),
                BillingCity = 'San Francisco'
            ));
        }
        insert accounts;
    }

    @isTest
    static void testGetRecentAccounts_returnsAtMostTen() {
        Test.startTest();
        List<Account> results = RecentAccountsController.getRecentAccounts();
        Test.stopTest();

        System.assert(results.size() <= 10, 'Should return at most 10 accounts');
        System.assert(!results.isEmpty(), 'Should return at least one account');
    }

    @isTest
    static void testGetRecentAccounts_orderedByCreatedDateDesc() {
        Test.startTest();
        List<Account> results = RecentAccountsController.getRecentAccounts();
        Test.stopTest();

        for (Integer i = 0; i < results.size() - 1; i++) {
            System.assert(
                results[i].CreatedDate >= results[i + 1].CreatedDate,
                'Results should be ordered newest first'
            );
        }
    }

    @isTest
    static void testGetRecentAccounts_includesRequiredFields() {
        Test.startTest();
        List<Account> results = RecentAccountsController.getRecentAccounts();
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Expected at least one result');
        Account first = results[0];
        System.assertNotEquals(null, first.Id,   'Id should be present');
        System.assertNotEquals(null, first.Name, 'Name should be present');
    }

    @isTest
    static void testGetRecentAccounts_emptyOrg_returnsEmptyList() {
        // Delete all accounts so the org has none
        delete [SELECT Id FROM Account];

        Test.startTest();
        List<Account> results = RecentAccountsController.getRecentAccounts();
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list when no accounts exist');
    }
}

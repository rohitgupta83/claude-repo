public with sharing class RecentAccountsController {

    @AuraEnabled(cacheable=true)
    public static List<Account> getRecentAccounts() {
        return [
            SELECT Id, Name, Industry, Phone, BillingCity,
                   Owner.Name, CreatedDate
            FROM Account
            WITH USER_MODE
            ORDER BY CreatedDate DESC
            LIMIT 10
        ];
    }
}

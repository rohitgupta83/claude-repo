public with sharing class OpportunityDashboardController {

    @AuraEnabled(cacheable=true)
    public static List<Opportunity> getOpportunities(String filterType) {
        if (filterType == 'ClosedWon') {
            return [
                SELECT Id, Name, StageName, Amount, CloseDate,
                       Account.Name, Owner.Name
                FROM Opportunity
                WHERE StageName = 'Closed Won'
                WITH USER_MODE
                ORDER BY CloseDate DESC
                LIMIT 200
            ];
        }
        // Default: open opportunities
        return [
            SELECT Id, Name, StageName, Amount, CloseDate,
                   Account.Name, Owner.Name
            FROM Opportunity
            WHERE IsClosed = false
            WITH USER_MODE
            ORDER BY CloseDate ASC
            LIMIT 200
        ];
    }
}

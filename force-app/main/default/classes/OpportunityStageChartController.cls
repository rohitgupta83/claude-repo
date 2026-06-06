public with sharing class OpportunityStageChartController {

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getOpportunitiesByStage() {
        List<Map<String, Object>> results = new List<Map<String, Object>>();

        for (AggregateResult ar : [
            SELECT StageName, COUNT(Id) oppCount, SUM(Amount) totalAmount
            FROM Opportunity
            WITH SECURITY_ENFORCED
            GROUP BY StageName
            ORDER BY StageName
        ]) {
            Decimal amt = (Decimal) ar.get('totalAmount');
            Map<String, Object> row = new Map<String, Object>{
                'stageName' => (String) ar.get('StageName'),
                'count'     => (Integer) ar.get('oppCount'),
                'totalAmount' => amt != null ? amt : 0
            };
            results.add(row);
        }

        return results;
    }
}

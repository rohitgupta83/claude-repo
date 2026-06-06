public with sharing class CandidateTriggerHandler {
    // Score thresholds for Priority assignment
    private static final Integer HIGH_THRESHOLD = 80;
    private static final Integer MEDIUM_THRESHOLD = 50;

    public static void calculateScore(
        List<Candidate__c> newList,
        Map<Id, Candidate__c> oldMap
    ) {
        for (Candidate__c candidate : newList) {
            if (oldMap == null || scoringFieldsChanged(candidate, oldMap.get(candidate.Id))) {
                Decimal score = experiencePoints(candidate.Experience__c) + sourcePoints(candidate.Source__c);
                candidate.Candidate_Score__c = score;
                candidate.Priority__c = derivePriority(score);
            }
        }
    }

    private static Boolean scoringFieldsChanged(Candidate__c newRec, Candidate__c oldRec) {
        return newRec.Experience__c != oldRec.Experience__c ||
               newRec.Source__c != oldRec.Source__c;
    }

    private static Decimal experiencePoints(Decimal years) {
        if (years == null || years <= 0) return 0;
        if (years <= 2)  return 15;
        if (years <= 5)  return 30;
        if (years <= 9)  return 45;
        return 60;
    }

    private static Decimal sourcePoints(String source) {
        if (source == null) return 5;
        switch on source {
            when 'Referral'            { return 40; }
            when 'LinkedIn'            { return 30; }
            when 'Job Board'           { return 20; }
            when 'Career Fair'         { return 15; }
            when 'Direct Application'  { return 10; }
            when else                  { return 5; }
        }
    }

    private static String derivePriority(Decimal score) {
        if (score >= HIGH_THRESHOLD)   return 'High';
        if (score >= MEDIUM_THRESHOLD) return 'Medium';
        return 'Low';
    }

    private static final Set<String> TERMINAL_STATUSES = new Set<String>{
        'Rejected', 'Withdrawn'
    };

    // Stamps today's date when Status first moves to Rejected or Withdrawn.
    // StaleCandidateCleanupBatch uses this date to find records idle for 90+ days.
    public static void stampStatusChangeDate(
        List<Candidate__c> newList,
        Map<Id, Candidate__c> oldMap
    ) {
        for (Candidate__c c : newList) {
            String oldStatus = (oldMap != null) ? oldMap.get(c.Id).Status__c : null;
            Boolean movedToTerminal = TERMINAL_STATUSES.contains(c.Status__c) &&
                                      c.Status__c != oldStatus;
            if (movedToTerminal) {
                c.Status_Changed_Date__c = Date.today();
            }
        }
    }
}

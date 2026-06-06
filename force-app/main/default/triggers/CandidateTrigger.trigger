trigger CandidateTrigger on Candidate__c(before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            CandidateTriggerHandler.calculateScore(Trigger.new, null);
            CandidateTriggerHandler.stampStatusChangeDate(Trigger.new, null);
        } else if (Trigger.isUpdate) {
            CandidateTriggerHandler.calculateScore(Trigger.new, Trigger.oldMap);
            CandidateTriggerHandler.stampStatusChangeDate(Trigger.new, Trigger.oldMap);
        }
    }
}

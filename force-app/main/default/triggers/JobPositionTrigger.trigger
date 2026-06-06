trigger JobPositionTrigger on Job_Position__c (after insert, after update) {
    List<Id> toPublish = new List<Id>();

    if (Trigger.isInsert) {
        for (Job_Position__c jp : Trigger.new) {
            toPublish.add(jp.Id);
        }
    } else if (Trigger.isUpdate) {
        // Only re-publish when a field visible to the job portal changes.
        for (Job_Position__c jp : Trigger.new) {
            Job_Position__c old = Trigger.oldMap.get(jp.Id);
            if (jp.Department__c != old.Department__c) {
                toPublish.add(jp.Id);
            }
        }
    }

    if (!toPublish.isEmpty()) {
        JobPortalCalloutService.publishJobPositions(toPublish);
    }
}

trigger OfferTrigger on Offer__c (after update) {
    // Collect only the Ids that transitioned TO 'Approved' in this batch,
    // then enqueue a single job — never enqueue inside the loop.
    Set<Id> approvedIds = new Set<Id>();
    for (Offer__c o : Trigger.new) {
        if (o.Status__c == 'Approved' && Trigger.oldMap.get(o.Id).Status__c != 'Approved') {
            approvedIds.add(o.Id);
        }
    }
    if (!approvedIds.isEmpty()) {
        System.enqueueJob(new OfferApprovalQueueable(approvedIds));
    }
}

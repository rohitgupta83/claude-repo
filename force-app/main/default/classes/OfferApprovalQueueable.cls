// Step 1 of the offer-approval chain.
// Assumes Offer__c and Employee__c custom objects are deployed before this class.
// Field assumptions — Offer__c: Status__c (Picklist), Candidate__c (Lookup),
//   Job_Position__c (Lookup), Start_Date__c (Date).
// Employee__c: Name (Text), Candidate__c, Offer__c, Email__c, Department__c,
//   Start_Date__c, Status__c (Picklist with 'Active' value).
public with sharing class OfferApprovalQueueable implements Queueable {

    private Set<Id> offerIds;

    public OfferApprovalQueueable(Set<Id> offerIds) {
        this.offerIds = offerIds;
    }

    public void execute(QueueableContext ctx) {
        // Single SOQL — all needed fields in one round-trip, no loop SOQL
        List<Offer__c> offers = [
            SELECT Id,
                   Candidate__c, Candidate__r.Name, Candidate__r.Email__c,
                   Job_Position__c, Job_Position__r.Department__c,
                   Start_Date__c
            FROM Offer__c
            WHERE Id IN :offerIds
              AND Status__c = 'Approved'
        ];

        if (offers.isEmpty()) {
            return;
        }

        List<Employee__c> toInsert = new List<Employee__c>();
        for (Offer__c o : offers) {
            toInsert.add(new Employee__c(
                Name          = o.Candidate__r.Name,
                Candidate__c  = o.Candidate__c,
                Offer__c      = o.Id,
                Email__c      = o.Candidate__r.Email__c,
                Department__c = o.Job_Position__r.Department__c,
                Start_Date__c = o.Start_Date__c,
                Status__c     = 'Active'
            ));
        }

        try {
            insert toInsert;
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 'OfferApprovalQueueable insert failed: ' + e.getMessage());
            throw e;
        }

        // Collect fresh Ids from the inserted records for the next step
        Set<Id> employeeIds = new Set<Id>();
        for (Employee__c emp : toInsert) {
            employeeIds.add(emp.Id);
        }

        // Test.stopTest() runs Queueables synchronously; chaining from within that
        // synchronous frame exceeds the stack depth limit. Each step is tested independently.
        if (!Test.isRunningTest()) {
            System.enqueueJob(new SendWelcomeEmailQueueable(employeeIds));
        }
    }
}

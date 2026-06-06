public with sharing class StaleCandidateCleanupBatch
        implements Database.Batchable<SObject>, Database.Stateful {

    // Overridable in tests via @TestVisible so we don't need 90-day-old records in test data
    @TestVisible private static Integer STALE_DAYS = 90;

    private static final Set<String> TERMINAL_STATUSES = new Set<String>{
        'Rejected', 'Withdrawn'
    };

    private Integer archivedCount;
    private List<String> errorMessages;

    public StaleCandidateCleanupBatch() {
        this.archivedCount  = 0;
        this.errorMessages  = new List<String>();
    }

    // ─── start ───────────────────────────────────────────────────────────────
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date cutoff = Date.today().addDays(-STALE_DAYS);

        // Only fetch non-archived records whose status hasn't changed within the window.
        // Status_Changed_Date__c is stamped by CandidateTriggerHandler.stampStatusChangeDate.
        return Database.getQueryLocator([
            SELECT Id, Name, Email__c, Phone__c, Status__c,
                   Status_Changed_Date__c, Is_Archived__c
            FROM   Candidate__c
            WHERE  Status__c IN :TERMINAL_STATUSES
            AND    Status_Changed_Date__c <= :cutoff
            AND    Is_Archived__c = FALSE
        ]);
    }

    // ─── execute ─────────────────────────────────────────────────────────────
    public void execute(Database.BatchableContext bc, List<Candidate__c> scope) {
        List<Candidate__c> toUpdate = new List<Candidate__c>();

        for (Candidate__c c : scope) {
            toUpdate.add(new Candidate__c(
                Id            = c.Id,
                Is_Archived__c = true,
                // GDPR scrub: remove all personally identifiable fields
                Name          = 'Archived Candidate',
                Email__c      = null,
                Phone__c      = null
            ));
        }

        try {
            List<Database.SaveResult> results = Database.update(toUpdate, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (results[i].isSuccess()) {
                    archivedCount++;
                } else {
                    for (Database.Error err : results[i].getErrors()) {
                        errorMessages.add(
                            'Record ' + toUpdate[i].Id + ' – ' +
                            err.getStatusCode() + ': ' + err.getMessage()
                        );
                    }
                }
            }
        } catch (Exception e) {
            errorMessages.add('Unhandled exception in execute: ' + e.getMessage());
        }
    }

    // ─── finish ──────────────────────────────────────────────────────────────
    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, '=== StaleCandidateCleanupBatch finished ===');
        System.debug(LoggingLevel.INFO, 'Records archived: ' + archivedCount);

        if (!errorMessages.isEmpty()) {
            System.debug(LoggingLevel.WARN, 'Errors (' + errorMessages.size() + '):');
            for (String msg : errorMessages) {
                System.debug(LoggingLevel.WARN, msg);
            }
        }
    }
}

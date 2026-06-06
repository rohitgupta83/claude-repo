public with sharing class StaleCandidateCleanupScheduler implements Schedulable {

    // Schedule via Anonymous Apex:
    //   System.schedule('Stale Candidate Cleanup', '0 0 1 * * ?', new StaleCandidateCleanupScheduler());
    // CRON breakdown: Seconds=0, Minutes=0, Hours=1 (1 AM), Day=every, Month=every, Weekday=any

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new StaleCandidateCleanupBatch(), 200);
    }
}

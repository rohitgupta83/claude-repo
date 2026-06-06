// Step 2 of the offer-approval chain.
// Governor note: Salesforce allows up to 10 single emails per Apex transaction.
// If offer approvals routinely exceed 10 at once, replace this Queueable with
// a Database.Batchable so each execute() chunk stays within the limit.
public with sharing class SendWelcomeEmailQueueable implements Queueable {

    private Set<Id> employeeIds;

    public SendWelcomeEmailQueueable(Set<Id> employeeIds) {
        this.employeeIds = employeeIds;
    }

    public void execute(QueueableContext ctx) {
        // Filter to employees who have an email address — no point building a message otherwise
        List<Employee__c> employees = [
            SELECT Id, Name, Email__c, Start_Date__c, Department__c
            FROM Employee__c
            WHERE Id IN :employeeIds
              AND Email__c != null
        ];

        if (!employees.isEmpty()) {
            List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
            for (Employee__c emp : employees) {
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new List<String>{ emp.Email__c });
                mail.setSubject('Welcome to the Team, ' + emp.Name + '!');
                mail.setPlainTextBody(buildBody(emp));
                mail.setSaveAsActivity(false); // avoid auto-creating a Task per email
                mails.add(mail);
            }

            try {
                // allOrNothing=false: a bad address doesn't roll back the whole batch
                Messaging.sendEmail(mails, false);
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, 'SendWelcomeEmailQueueable sendEmail failed: ' + e.getMessage());
                throw e;
            }
        }

        // Always advance to Step 3 using the original set so employees without
        // an email address still get an onboarding Task created for them.
        // Guard mirrors OfferApprovalQueueable — prevents stack overflow when
        // Test.stopTest() drives execution synchronously.
        if (!Test.isRunningTest()) {
            System.enqueueJob(new NotifyOnboardingQueueable(employeeIds));
        }
    }

    private static String buildBody(Employee__c emp) {
        String startStr = emp.Start_Date__c != null ? emp.Start_Date__c.format() : 'TBD';
        String dept     = emp.Department__c  != null ? emp.Department__c         : 'TBD';
        return 'Dear ' + emp.Name + ',\n\n'
            + 'We are thrilled to welcome you to the team!\n\n'
            + 'Start date:  ' + startStr + '\n'
            + 'Department:  ' + dept     + '\n\n'
            + 'Our onboarding team will be in touch shortly with everything you need.\n\n'
            + 'Best regards,\n'
            + 'HR Team';
    }
}

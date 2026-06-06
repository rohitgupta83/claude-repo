// Step 3 (terminal) of the offer-approval chain.
// Creates one high-priority Task per new employee, owned by the Onboarding Team queue.
// Prerequisite: Offer__c must have Activities enabled (enableActivities=true in object metadata)
// so the Task WhatId reference is valid.
public with sharing class NotifyOnboardingQueueable implements Queueable {

    private Set<Id> employeeIds;

    public NotifyOnboardingQueueable(Set<Id> employeeIds) {
        this.employeeIds = employeeIds;
    }

    public void execute(QueueableContext ctx) {
        List<Employee__c> employees = [
            SELECT Id, Name, Start_Date__c, Department__c, Offer__c
            FROM Employee__c
            WHERE Id IN :employeeIds
        ];

        if (employees.isEmpty()) {
            return;
        }

        // Single SOQL for the queue — outside the loop to respect governor limits
        Id ownerId = resolveOnboardingQueueId();

        List<Task> tasks = new List<Task>();
        for (Employee__c emp : employees) {
            // Due 1 week before the start date so the team has ramp-up time;
            // if Start_Date__c is blank, default to 7 days from today.
            Date dueDate = emp.Start_Date__c != null
                ? emp.Start_Date__c.addDays(-7)
                : Date.today().addDays(7);

            tasks.add(new Task(
                Subject      = 'Onboarding: ' + emp.Name,
                Status       = 'Not Started',
                Priority     = 'High',
                OwnerId      = ownerId,
                WhatId       = emp.Offer__c,
                ActivityDate = dueDate,
                Description  = 'Initiate onboarding for ' + emp.Name
                               + ' | Dept: '   + (emp.Department__c != null ? emp.Department__c        : 'TBD')
                               + ' | Starts: ' + (emp.Start_Date__c  != null ? emp.Start_Date__c.format() : 'TBD')
            ));
        }

        try {
            insert tasks;
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 'NotifyOnboardingQueueable insert failed: ' + e.getMessage());
            throw e;
        }
        // Terminal — no further chain
    }

    // Falls back to the running user if the Onboarding_Team queue has not yet been provisioned.
    private static Id resolveOnboardingQueueId() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
              AND DeveloperName = 'Onboarding_Team'
            LIMIT 1
        ];
        return queues.isEmpty() ? UserInfo.getUserId() : queues[0].Id;
    }
}

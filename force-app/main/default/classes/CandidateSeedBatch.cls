public with sharing class CandidateSeedBatch implements Database.Batchable<Integer>, Database.Stateful {

    private static final List<String> FIRST_NAMES = new List<String>{
        'James', 'Sarah', 'Michael', 'Emily', 'David',
        'Jessica', 'Robert', 'Ashley', 'William', 'Amanda',
        'Christopher', 'Stephanie', 'Matthew', 'Jennifer', 'Anthony',
        'Lisa', 'Mark', 'Michelle', 'Daniel', 'Kimberly',
        'Paul', 'Angela', 'Andrew', 'Nicole', 'Joshua',
        'Heather', 'Kevin', 'Samantha', 'Brian', 'Rebecca',
        'Priya', 'Omar', 'Mei', 'Carlos', 'Sofia'
    };

    private static final List<String> LAST_NAMES = new List<String>{
        'Smith', 'Johnson', 'Williams', 'Brown', 'Garcia',
        'Miller', 'Davis', 'Wilson', 'Martinez', 'Anderson',
        'Taylor', 'Thomas', 'Hernandez', 'Moore', 'Jackson',
        'White', 'Lopez', 'Lee', 'Gonzalez', 'Harris',
        'Clark', 'Lewis', 'Robinson', 'Walker', 'Perez',
        'Hall', 'Young', 'Allen', 'Sanchez', 'Wright',
        'King', 'Scott', 'Green', 'Baker', 'Adams',
        'Nelson', 'Carter', 'Mitchell', 'Patel', 'Kumar',
        'Sharma', 'Singh', 'Chen', 'Wang', 'Kim',
        'Nguyen', 'Rivera', 'Torres', 'Reed', 'Cook'
    };

    private static final List<String> EMAIL_DOMAINS = new List<String>{
        'gmail.com', 'yahoo.com', 'outlook.com',
        'hotmail.com', 'icloud.com', 'protonmail.com'
    };

    private static final List<String> AREA_CODES = new List<String>{
        '212', '310', '415', '312', '713',
        '404', '617', '206', '305', '702'
    };

    // Realistic spread: entry-level through senior
    private static final List<Integer> EXPERIENCE_POOL = new List<Integer>{
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 15, 18
    };

    private static final List<String> SOURCES = new List<String>{
        'Referral', 'LinkedIn', 'Job Board',
        'Career Fair', 'Direct Application', 'Other'
    };

    private Integer totalRecords;
    private Integer successCount;
    private List<String> errorMessages;

    public CandidateSeedBatch() {
        this(350);
    }

    public CandidateSeedBatch(Integer totalRecords) {
        this.totalRecords  = totalRecords;
        this.successCount  = 0;
        this.errorMessages = new List<String>();
    }

    public Iterable<Integer> start(Database.BatchableContext bc) {
        List<Integer> indexes = new List<Integer>();
        for (Integer i = 1; i <= totalRecords; i++) {
            indexes.add(i);
        }
        return indexes;
    }

    public void execute(Database.BatchableContext bc, List<Integer> scope) {
        List<Candidate__c> toInsert = new List<Candidate__c>();

        for (Integer i : scope) {
            Integer idx       = i - 1;
            String  firstName = FIRST_NAMES[Math.mod(idx, FIRST_NAMES.size())];
            String  lastName  = LAST_NAMES[Math.mod(idx, LAST_NAMES.size())];
            String  domain    = EMAIL_DOMAINS[Math.mod(idx, EMAIL_DOMAINS.size())];
            String  areaCode  = AREA_CODES[Math.mod(idx, AREA_CODES.size())];
            Integer prefix    = 200 + Math.mod(idx * 3, 800);
            Integer line      = 1000 + Math.mod(idx * 7, 9000);

            toInsert.add(new Candidate__c(
                Name          = firstName + ' ' + lastName,
                Email__c      = firstName.toLowerCase() + '.' + lastName.toLowerCase() + i + '@' + domain,
                Phone__c      = '(' + areaCode + ') ' + prefix + '-' + String.valueOf(line),
                Experience__c = EXPERIENCE_POOL[Math.mod(idx, EXPERIENCE_POOL.size())],
                Source__c     = SOURCES[Math.mod(idx, SOURCES.size())]
            ));
        }

        try {
            List<Database.SaveResult> results = Database.insert(toInsert, false);
            for (Integer j = 0; j < results.size(); j++) {
                if (results[j].isSuccess()) {
                    successCount++;
                } else {
                    for (Database.Error err : results[j].getErrors()) {
                        errorMessages.add('Index ' + scope[j] + ' – ' + err.getStatusCode() + ': ' + err.getMessage());
                    }
                }
            }
        } catch (Exception e) {
            errorMessages.add('Unhandled exception in execute: ' + e.getMessage());
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, '=== CandidateSeedBatch finished ===');
        System.debug(LoggingLevel.INFO, 'Successfully inserted: ' + successCount + ' / ' + totalRecords);
        if (!errorMessages.isEmpty()) {
            System.debug(LoggingLevel.WARN, 'Errors (' + errorMessages.size() + '):');
            for (String msg : errorMessages) {
                System.debug(LoggingLevel.WARN, msg);
            }
        }
    }
}

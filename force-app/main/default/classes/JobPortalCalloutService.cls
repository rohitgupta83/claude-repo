public with sharing class JobPortalCalloutService {

    @TestVisible
    private static final String ENDPOINT = 'https://api.naukri.com/v2/jobs';

    // Called from JobPositionTrigger after insert or meaningful field change.
    // Accepts List<Id> (primitive collection) — required by @future parameter rules.
    // One bulk POST keeps the transaction within the 100-callout governor limit.
    @future(callout=true)
    public static void publishJobPositions(List<Id> jobPositionIds) {
        if (jobPositionIds == null || jobPositionIds.isEmpty()) {
            return;
        }

        List<Job_Position__c> positions = [
            SELECT Id, Name, Department__c
            FROM   Job_Position__c
            WHERE  Id IN :jobPositionIds
        ];

        if (positions.isEmpty()) {
            return;
        }

        HttpRequest req = new HttpRequest();
        req.setEndpoint(ENDPOINT);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(buildPayload(positions));
        req.setTimeout(10000);

        try {
            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Job Portal callout failed — HTTP ' + res.getStatusCode() + ': ' + res.getBody()
                );
            }
        } catch (Exception e) {
            System.debug(
                LoggingLevel.ERROR,
                'Job Portal callout exception — ' + e.getMessage()
            );
        }
    }

    // Serialises a list of positions into a JSON array for the bulk endpoint.
    @TestVisible
    private static String buildPayload(List<Job_Position__c> positions) {
        List<Map<String, Object>> jobs = new List<Map<String, Object>>();
        for (Job_Position__c pos : positions) {
            jobs.add(new Map<String, Object>{
                'referenceId' => pos.Id,
                'title'       => pos.Name,
                'department'  => pos.Department__c
            });
        }
        return JSON.serialize(jobs);
    }
}

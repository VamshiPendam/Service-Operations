public with sharing class PartsUsedAsyncProcessor implements Queueable {
    private Set<Id> partsUsedIds;

    public PartsUsedAsyncProcessor(Set<Id> partsUsedIds) {
        this.partsUsedIds = partsUsedIds;
    }

    public void execute(QueueableContext context) {
        if (partsUsedIds.isEmpty()) {
            return;
        }

        List<Parts_Used__c> partsUsedRecords = [
            SELECT Id
            FROM Parts_Used__c
            WHERE Id IN :partsUsedIds
        ];

        for (Parts_Used__c partUsed : partsUsedRecords) {
            partUsed.Async_Processing_Status__c = 'Processed';
        }

        if (!partsUsedRecords.isEmpty()) {
            update partsUsedRecords;
        }
    }
}

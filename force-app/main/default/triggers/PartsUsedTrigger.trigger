trigger PartsUsedTrigger on Parts_Used__c (
    before insert,
    before update,
    after insert,
    after update,
    after delete
) {
    if (Trigger.isBefore) {
        PartsUsedTriggerHandler.beforeSave(
            Trigger.new,
            Trigger.isUpdate ? Trigger.oldMap : null
        );
    } else if (Trigger.isDelete) {
        PartsUsedTriggerHandler.afterDelete(Trigger.old);
    } else {
        PartsUsedTriggerHandler.afterSave(
            Trigger.new,
            Trigger.isUpdate ? Trigger.oldMap : null
        );
        if (Trigger.isInsert) {
            System.enqueueJob(
                new PartsUsedAsyncProcessor(Trigger.newMap.keySet())
            );
        }
    }
}

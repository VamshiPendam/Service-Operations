trigger SparePartTrigger on Spare_Part__c (before insert, before update) {
    PartsUsedTriggerHandler.beforeSparePartSave(Trigger.new);
}

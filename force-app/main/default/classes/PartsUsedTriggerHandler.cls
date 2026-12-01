public without sharing class PartsUsedTriggerHandler {
    public static void beforeSave(
        List<Parts_Used__c> newRecords,
        Map<Id, Parts_Used__c> oldMap
    ) {
        Set<Id> sparePartIds = new Set<Id>();
        for (Parts_Used__c record : newRecords) {
            if (record.Spare_Part__c != null) {
                sparePartIds.add(record.Spare_Part__c);
            }
        }

        Map<Id, Spare_Part__c> sparePartsById = new Map<Id, Spare_Part__c>();
        if (!sparePartIds.isEmpty()) {
            sparePartsById = new Map<Id, Spare_Part__c>([
                SELECT Id, Unit_Price__c
                FROM Spare_Part__c
                WHERE Id IN :sparePartIds
            ]);
        }

        for (Parts_Used__c record : newRecords) {
            Parts_Used__c oldRecord =
                oldMap == null ? null : oldMap.get(record.Id);
            Boolean sparePartChanged =
                oldRecord != null &&
                oldRecord.Spare_Part__c != record.Spare_Part__c;

            if (
                record.Spare_Part__c != null &&
                sparePartsById.containsKey(record.Spare_Part__c) &&
                (sparePartChanged || record.Unit_Price__c == null)
            ) {
                record.Unit_Price__c =
                    sparePartsById.get(record.Spare_Part__c).Unit_Price__c;
            }
        }

        validateAvailableStock(newRecords, oldMap);
    }

    public static void afterSave(
        List<Parts_Used__c> newRecords,
        Map<Id, Parts_Used__c> oldMap
    ) {
        applyInventoryChanges(newRecords, oldMap, null);
    }

    public static void afterDelete(List<Parts_Used__c> oldRecords) {
        applyInventoryChanges(null, null, oldRecords);
    }

    public static void beforeSparePartSave(List<Spare_Part__c> records) {
        for (Spare_Part__c record : records) {
            Decimal availableQuantity = record.Available_Quantity__c == null
                ? 0
                : record.Available_Quantity__c;

            if (availableQuantity <= 0) {
                record.Part_Status__c = 'Out of Stock';
            } else if (
                record.Reorder_Level__c != null &&
                availableQuantity <= record.Reorder_Level__c
            ) {
                record.Part_Status__c = 'Low Stock';
            } else {
                record.Part_Status__c = 'Available';
            }
        }
    }

    private static void validateAvailableStock(
        List<Parts_Used__c> newRecords,
        Map<Id, Parts_Used__c> oldMap
    ) {
        Map<Id, Decimal> deltas = calculateInventoryDeltas(
            newRecords,
            oldMap,
            null
        );
        if (deltas.isEmpty()) {
            return;
        }

        Map<Id, Spare_Part__c> sparePartsById = lockSpareParts(deltas.keySet());
        for (Id sparePartId : deltas.keySet()) {
            Spare_Part__c sparePart = sparePartsById.get(sparePartId);
            if (sparePart == null) {
                continue;
            }

            Decimal availableQuantity = sparePart.Available_Quantity__c == null
                ? 0
                : sparePart.Available_Quantity__c;
            if (availableQuantity - deltas.get(sparePartId) < 0) {
                for (Parts_Used__c record : newRecords) {
                    Parts_Used__c oldRecord =
                        oldMap == null ? null : oldMap.get(record.Id);
                    Decimal oldQuantity =
                        oldRecord != null &&
                        oldRecord.Spare_Part__c == sparePartId &&
                        oldRecord.Quantity_Used__c != null
                            ? oldRecord.Quantity_Used__c
                            : 0;
                    Decimal newQuantity =
                        record.Spare_Part__c == sparePartId &&
                        record.Quantity_Used__c != null
                            ? record.Quantity_Used__c
                            : 0;

                    if (newQuantity > oldQuantity) {
                        record.addError(
                            'Insufficient inventory for this spare part. ' +
                            'Available quantity: ' +
                            availableQuantity +
                            '.'
                        );
                    }
                }
            }
        }
    }

    private static void applyInventoryChanges(
        List<Parts_Used__c> newRecords,
        Map<Id, Parts_Used__c> oldMap,
        List<Parts_Used__c> deletedRecords
    ) {
        Map<Id, Decimal> deltas = calculateInventoryDeltas(
            newRecords,
            oldMap,
            deletedRecords
        );
        if (deltas.isEmpty()) {
            return;
        }

        Map<Id, Spare_Part__c> sparePartsById = lockSpareParts(deltas.keySet());
        List<Spare_Part__c> sparePartsToUpdate = new List<Spare_Part__c>();

        for (Id sparePartId : deltas.keySet()) {
            Spare_Part__c sparePart = sparePartsById.get(sparePartId);
            if (sparePart == null) {
                continue;
            }

            Decimal availableQuantity = sparePart.Available_Quantity__c == null
                ? 0
                : sparePart.Available_Quantity__c;
            sparePart.Available_Quantity__c =
                availableQuantity - deltas.get(sparePartId);
            sparePartsToUpdate.add(sparePart);
        }

        if (!sparePartsToUpdate.isEmpty()) {
            update sparePartsToUpdate;
        }
    }

    private static Map<Id, Decimal> calculateInventoryDeltas(
        List<Parts_Used__c> newRecords,
        Map<Id, Parts_Used__c> oldMap,
        List<Parts_Used__c> deletedRecords
    ) {
        Map<Id, Decimal> deltas = new Map<Id, Decimal>();

        if (oldMap != null) {
            for (Parts_Used__c oldRecord : oldMap.values()) {
                addDelta(
                    deltas,
                    oldRecord.Spare_Part__c,
                    -quantityOrZero(oldRecord.Quantity_Used__c)
                );
            }
        } else if (deletedRecords != null) {
            for (Parts_Used__c deletedRecord : deletedRecords) {
                addDelta(
                    deltas,
                    deletedRecord.Spare_Part__c,
                    -quantityOrZero(deletedRecord.Quantity_Used__c)
                );
            }
        }

        if (newRecords != null) {
            for (Parts_Used__c newRecord : newRecords) {
                addDelta(
                    deltas,
                    newRecord.Spare_Part__c,
                    quantityOrZero(newRecord.Quantity_Used__c)
                );
            }
        }

        for (Id sparePartId : new List<Id>(deltas.keySet())) {
            if (deltas.get(sparePartId) == 0) {
                deltas.remove(sparePartId);
            }
        }
        return deltas;
    }

    private static void addDelta(
        Map<Id, Decimal> deltas,
        Id sparePartId,
        Decimal delta
    ) {
        if (sparePartId == null) {
            return;
        }
        Decimal currentDelta = deltas.containsKey(sparePartId)
            ? deltas.get(sparePartId)
            : 0;
        deltas.put(sparePartId, currentDelta + delta);
    }

    private static Decimal quantityOrZero(Decimal quantity) {
        return quantity == null ? 0 : quantity;
    }

    private static Map<Id, Spare_Part__c> lockSpareParts(Set<Id> sparePartIds) {
        Map<Id, Spare_Part__c> sparePartsById = new Map<Id, Spare_Part__c>();
        if (sparePartIds.isEmpty()) {
            return sparePartsById;
        }

        return new Map<Id, Spare_Part__c>([
            SELECT Id, Available_Quantity__c, Reorder_Level__c
            FROM Spare_Part__c
            WHERE Id IN :sparePartIds
            FOR UPDATE
        ]);
    }
}

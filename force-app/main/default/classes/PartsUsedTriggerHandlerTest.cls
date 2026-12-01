@IsTest
private class PartsUsedTriggerHandlerTest {
    private static Spare_Part__c createSparePart(
        String partName,
        Decimal quantity,
        Decimal unitPrice,
        Decimal reorderLevel
    ) {
        Spare_Part__c sparePart = new Spare_Part__c(
            Name = partName,
            Available_Quantity__c = quantity,
            Unit_Price__c = unitPrice,
            Reorder_Level__c = reorderLevel
        );
        insert sparePart;
        return sparePart;
    }

    private static Repair__c createRepair() {
        Service_Request__c serviceRequest = new Service_Request__c(
            Name = 'Test Service Request'
        );
        insert serviceRequest;

        Repair__c repair = new Repair__c(
            Name = 'Test Repair',
            Service_Request__c = serviceRequest.Id
        );
        insert repair;
        return repair;
    }

    @IsTest
    static void insertUpdateAndDeleteAdjustInventoryAndPrice() {
        Spare_Part__c sparePart = createSparePart(
            'Filter',
            10,
            12,
            2
        );
        Repair__c repair = createRepair();
        Parts_Used__c partUsed = new Parts_Used__c(
            Name = 'Filter Used',
            Repair__c = repair.Id,
            Spare_Part__c = sparePart.Id,
            Quantity_Used__c = 3
        );

        Test.startTest();
        insert partUsed;
        partUsed = [
            SELECT Id, Unit_Price__c, Total_Part_Cost__c
            FROM Parts_Used__c
            WHERE Id = :partUsed.Id
        ];
        System.assertEquals(12, partUsed.Unit_Price__c);
        System.assertEquals(36, partUsed.Total_Part_Cost__c);

        sparePart = [
            SELECT Available_Quantity__c, Part_Status__c
            FROM Spare_Part__c
            WHERE Id = :sparePart.Id
        ];
        System.assertEquals(7, sparePart.Available_Quantity__c);
        System.assertEquals('Available', sparePart.Part_Status__c);

        update new Parts_Used__c(
            Id = partUsed.Id,
            Quantity_Used__c = 8
        );
        sparePart = [
            SELECT Available_Quantity__c, Part_Status__c
            FROM Spare_Part__c
            WHERE Id = :sparePart.Id
        ];
        System.assertEquals(2, sparePart.Available_Quantity__c);
        System.assertEquals('Low Stock', sparePart.Part_Status__c);

        Database.SaveResult insufficientStock = Database.update(
            new Parts_Used__c(
                Id = partUsed.Id,
                Quantity_Used__c = 11
            ),
            false
        );
        System.assertEquals(false, insufficientStock.isSuccess());
        System.assert(
            insufficientStock.getErrors()[0].getMessage().contains(
                'Insufficient inventory'
            ),
            insufficientStock.getErrors()[0].getMessage()
        );

        delete new Parts_Used__c(Id = partUsed.Id);
        sparePart = [
            SELECT Available_Quantity__c, Part_Status__c
            FROM Spare_Part__c
            WHERE Id = :sparePart.Id
        ];
        System.assertEquals(10, sparePart.Available_Quantity__c);
        System.assertEquals('Available', sparePart.Part_Status__c);
        Test.stopTest();
    }

    @IsTest
    static void bulkInsertProcessesAsyncAndKeepsInventorySynchronous() {
        Spare_Part__c sparePart = createSparePart(
            'Bulk Test Part',
            10,
            5,
            2
        );
        Repair__c repair = createRepair();
        List<Parts_Used__c> partsUsedRecords = new List<Parts_Used__c>{
            new Parts_Used__c(
                Name = 'Bulk Part One',
                Repair__c = repair.Id,
                Spare_Part__c = sparePart.Id,
                Quantity_Used__c = 1
            ),
            new Parts_Used__c(
                Name = 'Bulk Part Two',
                Repair__c = repair.Id,
                Spare_Part__c = sparePart.Id,
                Quantity_Used__c = 2
            )
        };

        Test.startTest();
        insert partsUsedRecords;
        Test.stopTest();

        Set<Id> partsUsedIds = new Set<Id>{
            partsUsedRecords[0].Id,
            partsUsedRecords[1].Id
        };
        List<Parts_Used__c> processedRecords = [
            SELECT Async_Processing_Status__c
            FROM Parts_Used__c
            WHERE Id IN :partsUsedIds
        ];
        System.assertEquals(2, processedRecords.size());
        for (Parts_Used__c partUsed : processedRecords) {
            System.assertEquals('Processed', partUsed.Async_Processing_Status__c);
        }

        sparePart = [
            SELECT Available_Quantity__c
            FROM Spare_Part__c
            WHERE Id = :sparePart.Id
        ];
        System.assertEquals(7, sparePart.Available_Quantity__c);
    }

    @IsTest
    static void changingSparePartRestocksOldPartAndConsumesNewPart() {
        Spare_Part__c firstPart = createSparePart('First Part', 5, 4, 1);
        Spare_Part__c secondPart = createSparePart('Second Part', 6, 9, 1);
        Repair__c repair = createRepair();
        Parts_Used__c partUsed = new Parts_Used__c(
            Name = 'Changed Part',
            Repair__c = repair.Id,
            Spare_Part__c = firstPart.Id,
            Quantity_Used__c = 2
        );
        insert partUsed;

        Database.SaveResult reassignResult = Database.update(
            new Parts_Used__c(
                Id = partUsed.Id,
                Spare_Part__c = secondPart.Id
            ),
            false
        );
        System.assert(
            reassignResult.isSuccess(),
            reassignResult.getErrors().isEmpty()
                ? 'Part reassignment failed.'
                : reassignResult.getErrors()[0].getMessage()
        );

        Set<Id> sparePartIds = new Set<Id>{ firstPart.Id, secondPart.Id };
        Map<Id, Spare_Part__c> sparePartsById = new Map<Id, Spare_Part__c>([
            SELECT Id, Available_Quantity__c
            FROM Spare_Part__c
            WHERE Id IN :sparePartIds
        ]);
        System.assertEquals(5, sparePartsById.get(firstPart.Id).Available_Quantity__c);
        System.assertEquals(4, sparePartsById.get(secondPart.Id).Available_Quantity__c);

        partUsed = [
            SELECT Unit_Price__c
            FROM Parts_Used__c
            WHERE Id = :partUsed.Id
        ];
        System.assertEquals(9, partUsed.Unit_Price__c);
    }

    @IsTest
    static void stockStatusIsSetWhenSparePartIsCreated() {
        Spare_Part__c sparePart = createSparePart('Empty Part', 0, 3, 1);
        sparePart = [
            SELECT Part_Status__c
            FROM Spare_Part__c
            WHERE Id = :sparePart.Id
        ];
        System.assertEquals('Out of Stock', sparePart.Part_Status__c);
    }

    @IsTest
    static void recordsWithoutSparePartDoNotChangeInventory() {
        Repair__c repair = createRepair();
        Parts_Used__c partUsed = new Parts_Used__c(
            Name = 'Customer Supplied Part',
            Repair__c = repair.Id,
            Quantity_Used__c = 1,
            Unit_Price__c = 7
        );

        insert partUsed;
        update new Parts_Used__c(
            Id = partUsed.Id,
            Quantity_Used__c = 2
        );

        partUsed = [
            SELECT Quantity_Used__c, Unit_Price__c
            FROM Parts_Used__c
            WHERE Id = :partUsed.Id
        ];
        System.assertEquals(2, partUsed.Quantity_Used__c);
        System.assertEquals(7, partUsed.Unit_Price__c);
    }
}

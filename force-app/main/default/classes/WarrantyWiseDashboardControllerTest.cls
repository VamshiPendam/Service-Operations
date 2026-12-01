@IsTest
private class WarrantyWiseDashboardControllerTest {
  @IsTest
  static void returnsTechnicianAndServiceCounts() {
    insert new List<Technician__c>{
      new Technician__c(
        Name = 'Available Technician',
        Active__c = true,
        Availability_Status__c = 'Available'
      ),
      new Technician__c(
        Name = 'Busy Technician',
        Active__c = true,
        Availability_Status__c = 'Busy,'
      ),
      new Technician__c(
        Name = 'Unavailable Technician',
        Active__c = true,
        Availability_Status__c = 'Unavailable'
      ),
      new Technician__c(
        Name = 'Inactive Technician',
        Active__c = false,
        Availability_Status__c = 'Unavailable'
      )
    };

    insert new List<Spare_Part__c>{
      new Spare_Part__c(
        Name = 'Healthy Spare Part',
        Available_Quantity__c = 20,
        Reorder_Level__c = 5
      ),
      new Spare_Part__c(
        Name = 'Low Stock Spare Part',
        Available_Quantity__c = 3,
        Reorder_Level__c = 5
      ),
      new Spare_Part__c(
        Name = 'Out of Stock Spare Part',
        Available_Quantity__c = 0,
        Reorder_Level__c = 5
      )
    };

    Service_Request__c request = new Service_Request__c(
      Name = 'Open Request',
      Service_Status__c = 'New'
    );
    insert request;

    insert new Service_Appointment__c(
      Name = 'Today Appointment',
      Service_Request__c = request.Id,
      Appointment_Start__c = System.now(),
      Appointment_Status__c = 'Scheduled'
    );

    Product_Registration__c product = new Product_Registration__c(
      Name = 'Active Product Registration',
      Product_Name__c = 'Refrigerator',
      Product_Category__c = 'Refrigerator',
      Serial_Number__c = 'SER123456',
      Product_Status__c = 'Active'
    );
    insert product;

    insert new Product_Registration__c(
      Name = 'Inactive Product Registration',
      Product_Name__c = 'Inactive Laptop',
      Product_Status__c = 'Inactive'
    );

    insert new Warranty__c(
      Name = 'Active Warranty',
      Product_Registration__c = product.Id,
      Warranty_Status__c = 'Active',
      Warranty_Start_Date__c = Date.today().addDays(-30),
      Warranty_End_Date__c = Date.today().addDays(15)
    );

    Test.startTest();
    WarrantyWiseDashboardMetrics metrics = WarrantyWiseDashboardController.getDashboardMetrics();
    Test.stopTest();

    System.assertEquals(4, metrics.totalTechnicians);
    System.assertEquals(1, metrics.availableTechnicians);
    System.assertEquals(1, metrics.busyTechnicians);
    System.assertEquals(1, metrics.unavailableTechnicians);
    System.assertEquals(1, metrics.openServiceRequests);
    System.assertEquals(1, metrics.todayAppointments);
    System.assertEquals(1, metrics.activeWarranties);
    System.assertEquals(2, metrics.registeredProducts);
    System.assertEquals(1, metrics.availableSpareParts);
    System.assertEquals(1, metrics.lowStockParts);
    System.assertEquals(1, metrics.outOfStockParts);
    System.assertEquals(1, metrics.expiringWarranties);

    List<WarrantyWiseServiceRequestSummary> requests = WarrantyWiseDashboardController.getOpenServiceRequests();
    System.assertEquals(1, requests.size());
    System.assertEquals('Open Request', requests[0].requestName);
    System.assertEquals('Customer not linked', requests[0].customerName);
    System.assertEquals('Unassigned', requests[0].technicianName);
    System.assertEquals('Date not set', requests[0].requestDate);

    List<WarrantyWiseProductSummary> availableProducts = WarrantyWiseDashboardController.getAvailableProducts();
    System.assertEquals(1, availableProducts.size());
    System.assertEquals(product.Id, availableProducts[0].recordId);
    System.assertEquals('Refrigerator', availableProducts[0].productName);
    System.assertEquals('Active', availableProducts[0].status);

    List<WarrantyWiseProductSummary> expiringProducts = WarrantyWiseDashboardController.getExpiringProducts();
    System.assertEquals(1, expiringProducts.size());
    System.assertNotEquals(null, expiringProducts[0].recordId);
    System.assertEquals('Refrigerator', expiringProducts[0].productName);
    System.assertEquals(15, expiringProducts[0].daysUntilExpiry);
  }
}

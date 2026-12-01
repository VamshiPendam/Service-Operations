public with sharing class WarrantyWiseDashboardController {
  @AuraEnabled(cacheable=true)
  public static WarrantyWiseDashboardMetrics getDashboardMetrics() {
    WarrantyWiseDashboardMetrics metrics = new WarrantyWiseDashboardMetrics();

    for (AggregateResult technicianGroup : [
      SELECT Active__c, Availability_Status__c, COUNT(Id)
      FROM Technician__c
      GROUP BY Active__c, Availability_Status__c
    ]) {
      Integer countInGroup = (Integer) technicianGroup.get('expr0');
      Boolean isActive = (Boolean) technicianGroup.get('Active__c');
      String availability = (String) technicianGroup.get(
        'Availability_Status__c'
      );

      metrics.totalTechnicians += countInGroup;
      if (isActive == true && availability == 'Available') {
        metrics.availableTechnicians += countInGroup;
      } else if (
        isActive == true && (availability == 'Busy' || availability == 'Busy,')
      ) {
        metrics.busyTechnicians += countInGroup;
      } else if (isActive == true && availability == 'Unavailable') {
        metrics.unavailableTechnicians += countInGroup;
      }
    }

    for (AggregateResult partGroup : [
      SELECT Part_Status__c, COUNT(Id) partsCount
      FROM Spare_Part__c
      GROUP BY Part_Status__c
    ]) {
      Integer countInGroup = (Integer) partGroup.get('partsCount');
      String partStatus = (String) partGroup.get('Part_Status__c');

      if (partStatus == 'Available') {
        metrics.availableSpareParts = countInGroup;
      } else if (partStatus == 'Low Stock') {
        metrics.lowStockParts = countInGroup;
      } else if (partStatus == 'Out of Stock') {
        metrics.outOfStockParts = countInGroup;
      }
    }

    metrics.openServiceRequests = [
      SELECT COUNT()
      FROM Service_Request__c
      WHERE
        Service_Status__c IN (
          'New',
          'Assigned',
          'Scheduled',
          'In Progress',
          'Waiting for Parts'
        )
    ];
    Date today = Date.today();
    Date warrantyWindowEnd = today.addDays(30);
    Datetime startOfToday = Datetime.newInstance(
      today,
      Time.newInstance(0, 0, 0, 0)
    );
    Datetime startOfTomorrow = startOfToday.addDays(1);
    metrics.todayAppointments = [
      SELECT COUNT()
      FROM Service_Appointment__c
      WHERE
        Appointment_Start__c >= :startOfToday
        AND Appointment_Start__c < :startOfTomorrow
        AND Appointment_Status__c IN ('Scheduled', 'Rescheduled')
    ];

    metrics.activeWarranties = [
      SELECT COUNT()
      FROM Warranty__c
      WHERE Warranty_Status__c = 'Active'
    ];
    metrics.expiringWarranties = [
      SELECT COUNT()
      FROM Warranty__c
      WHERE
        Warranty_Status__c = 'Active'
        AND Warranty_End_Date__c >= :today
        AND Warranty_End_Date__c <= :warrantyWindowEnd
    ];
    metrics.registeredProducts = [
      SELECT COUNT()
      FROM Product_Registration__c
    ];

    return metrics;
  }

  @AuraEnabled(cacheable=true)
  public static List<WarrantyWiseProductSummary> getAvailableProducts() {
    List<WarrantyWiseProductSummary> summaries = new List<WarrantyWiseProductSummary>();

    for (Product_Registration__c product : [
      SELECT
        Id,
        Name,
        Product_Name__c,
        Product_Category__c,
        Serial_Number__c,
        Product_Status__c,
        Contact__r.Name
      FROM Product_Registration__c
      WHERE Product_Status__c = 'Active'
      ORDER BY CreatedDate DESC
      LIMIT 6
    ]) {
      WarrantyWiseProductSummary summary = new WarrantyWiseProductSummary();
      summary.recordId = product.Id;
      summary.productName = String.isBlank(product.Product_Name__c)
        ? product.Name
        : product.Product_Name__c;
      summary.productCategory = product.Product_Category__c;
      summary.serialNumber = product.Serial_Number__c;
      summary.customerName = product.Contact__r == null
        ? 'Customer not linked'
        : product.Contact__r.Name;
      summary.status = product.Product_Status__c;
      summaries.add(summary);
    }

    return summaries;
  }

  @AuraEnabled(cacheable=true)
  public static List<WarrantyWiseProductSummary> getExpiringProducts() {
    List<WarrantyWiseProductSummary> summaries = new List<WarrantyWiseProductSummary>();
    Date today = Date.today();
    Date warrantyWindowEnd = today.addDays(30);

    for (Warranty__c warranty : [
      SELECT
        Id,
        Warranty_Status__c,
        Warranty_End_Date__c,
        Product_Registration__r.Name,
        Product_Registration__r.Product_Name__c,
        Product_Registration__r.Product_Category__c,
        Product_Registration__r.Serial_Number__c,
        Product_Registration__r.Contact__r.Name
      FROM Warranty__c
      WHERE
        Warranty_Status__c = 'Active'
        AND Warranty_End_Date__c >= :today
        AND Warranty_End_Date__c <= :warrantyWindowEnd
      ORDER BY Warranty_End_Date__c ASC
      LIMIT 6
    ]) {
      Product_Registration__c product = warranty.Product_Registration__r;
      WarrantyWiseProductSummary summary = new WarrantyWiseProductSummary();
      summary.recordId = warranty.Id;
      summary.productName = String.isBlank(product.Product_Name__c)
        ? product.Name
        : product.Product_Name__c;
      summary.productCategory = product.Product_Category__c;
      summary.serialNumber = product.Serial_Number__c;
      summary.customerName = product.Contact__r == null
        ? 'Customer not linked'
        : product.Contact__r.Name;
      summary.status = warranty.Warranty_Status__c;
      summary.warrantyEndDate = warranty.Warranty_End_Date__c;
      summary.daysUntilExpiry = today.daysBetween(
        warranty.Warranty_End_Date__c
      );
      summaries.add(summary);
    }

    return summaries;
  }

  @AuraEnabled(cacheable=true)
  public static List<WarrantyWiseServiceRequestSummary> getOpenServiceRequests() {
    List<WarrantyWiseServiceRequestSummary> summaries = new List<WarrantyWiseServiceRequestSummary>();

    for (Service_Request__c request : [
      SELECT
        Id,
        Name,
        Service_Status__c,
        Service_Type__c,
        Request_Date__c,
        Contact__r.Name,
        Assigned_Technician__r.Name
      FROM Service_Request__c
      WHERE
        Service_Status__c IN (
          'New',
          'Assigned',
          'Scheduled',
          'In Progress',
          'Waiting for Parts'
        )
      ORDER BY Request_Date__c ASC
      LIMIT 6
    ]) {
      WarrantyWiseServiceRequestSummary summary = new WarrantyWiseServiceRequestSummary();
      summary.requestId = request.Id;
      summary.requestName = request.Name;
      summary.status = request.Service_Status__c;
      summary.serviceType = String.isBlank(request.Service_Type__c)
        ? 'Service request'
        : request.Service_Type__c;
      summary.customerName = request.Contact__r == null
        ? 'Customer not linked'
        : request.Contact__r.Name;
      summary.technicianName = request.Assigned_Technician__r == null
        ? 'Unassigned'
        : request.Assigned_Technician__r.Name;
      summary.requestDate = request.Request_Date__c == null
        ? 'Date not set'
        : request.Request_Date__c.format();
      summaries.add(summary);
    }

    return summaries;
  }
}

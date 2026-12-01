public class WarrantyWiseDashboardMetrics {
  @AuraEnabled
  public Integer totalTechnicians { get; set; }
  @AuraEnabled
  public Integer availableTechnicians { get; set; }
  @AuraEnabled
  public Integer busyTechnicians { get; set; }
  @AuraEnabled
  public Integer unavailableTechnicians { get; set; }
  @AuraEnabled
  public Integer openServiceRequests { get; set; }
  @AuraEnabled
  public Integer todayAppointments { get; set; }
  @AuraEnabled
  public Integer activeWarranties { get; set; }
  @AuraEnabled
  public Integer registeredProducts { get; set; }
  @AuraEnabled
  public Integer availableSpareParts { get; set; }
  @AuraEnabled
  public Integer lowStockParts { get; set; }
  @AuraEnabled
  public Integer outOfStockParts { get; set; }
  @AuraEnabled
  public Integer expiringWarranties { get; set; }

  public WarrantyWiseDashboardMetrics() {
    totalTechnicians = 0;
    availableTechnicians = 0;
    busyTechnicians = 0;
    unavailableTechnicians = 0;
    openServiceRequests = 0;
    todayAppointments = 0;
    activeWarranties = 0;
    registeredProducts = 0;
    availableSpareParts = 0;
    lowStockParts = 0;
    outOfStockParts = 0;
    expiringWarranties = 0;
  }
}

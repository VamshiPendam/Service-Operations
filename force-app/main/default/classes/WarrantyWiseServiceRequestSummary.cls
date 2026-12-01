public class WarrantyWiseServiceRequestSummary {
  @AuraEnabled
  public Id requestId { get; set; }
  @AuraEnabled
  public String requestName { get; set; }
  @AuraEnabled
  public String status { get; set; }
  @AuraEnabled
  public String serviceType { get; set; }
  @AuraEnabled
  public String customerName { get; set; }
  @AuraEnabled
  public String technicianName { get; set; }
  @AuraEnabled
  public String requestDate { get; set; }
}

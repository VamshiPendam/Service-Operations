public class WarrantyWiseProductSummary {
  @AuraEnabled
  public Id recordId { get; set; }
  @AuraEnabled
  public String productName { get; set; }
  @AuraEnabled
  public String productCategory { get; set; }
  @AuraEnabled
  public String serialNumber { get; set; }
  @AuraEnabled
  public String customerName { get; set; }
  @AuraEnabled
  public String status { get; set; }
  @AuraEnabled
  public Date warrantyEndDate { get; set; }
  @AuraEnabled
  public Integer daysUntilExpiry { get; set; }
}

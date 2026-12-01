import { NavigationMixin } from "lightning/navigation";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from "@salesforce/apex";
import SERVICE_REQUEST_OBJECT from "@salesforce/schema/Service_Request__c";
import NAME_FIELD from "@salesforce/schema/Service_Request__c.Name";
import CONTACT_FIELD from "@salesforce/schema/Service_Request__c.Contact__c";
import PRODUCT_REGISTRATION_FIELD from "@salesforce/schema/Service_Request__c.Product_Registration__c";
import WARRANTY_FIELD from "@salesforce/schema/Service_Request__c.Warranty__c";
import SERVICE_TYPE_FIELD from "@salesforce/schema/Service_Request__c.Service_Type__c";
import REQUEST_DATE_FIELD from "@salesforce/schema/Service_Request__c.Request_Date__c";
import SERVICE_STATUS_FIELD from "@salesforce/schema/Service_Request__c.Service_Status__c";
import SERVICE_LOCATION_FIELD from "@salesforce/schema/Service_Request__c.Service_Location__c";
import ISSUE_DESCRIPTION_FIELD from "@salesforce/schema/Service_Request__c.Issue_Description__c";
import ASSIGNED_TECHNICIAN_FIELD from "@salesforce/schema/Service_Request__c.Assigned_Technician__c";
import { LightningElement, wire } from "lwc";
import getOpenServiceRequests from "@salesforce/apex/WarrantyWiseDashboardController.getOpenServiceRequests";

const STATUS_CLASSES = {
  New: "status-badge status-new",
  Assigned: "status-badge status-assigned",
  Scheduled: "status-badge status-scheduled",
  "In Progress": "status-badge status-progress",
  "Waiting for Parts": "status-badge status-waiting"
};

const OBJECT_LINKS = [
  {
    label: "Requests",
    description: "Manage incoming work",
    objectApiName: "Service_Request__c",
    iconName: "standard:case"
  },
  {
    label: "Technicians",
    description: "Check team availability",
    objectApiName: "Technician__c",
    iconName: "standard:avatar"
  },
  {
    label: "Contacts",
    description: "View customer profiles",
    objectApiName: "Contact",
    iconName: "standard:contact"
  },
  {
    label: "Registrations",
    description: "Browse registered products",
    objectApiName: "Product_Registration__c",
    iconName: "standard:product"
  },
  {
    label: "Warranties",
    description: "Review coverage details",
    objectApiName: "Warranty__c",
    iconName: "standard:service_contract"
  },
  {
    label: "Appointments",
    description: "See scheduled visits",
    objectApiName: "Service_Appointment__c",
    iconName: "standard:event"
  },
  {
    label: "Spare Parts",
    description: "Track stock and reorders",
    objectApiName: "Spare_Part__c",
    iconName: "standard:product"
  }
];

function getErrorMessage(error, fallback) {
  if (error && Array.isArray(error.body)) {
    return error.body.map((item) => item.message).join(", ");
  }

  if (error && error.body && error.body.message) {
    return error.body.message;
  }

  return (error && error.message) || fallback;
}

export default class ServiceRequestQueue extends NavigationMixin(
  LightningElement
) {
  serviceRequestObject = SERVICE_REQUEST_OBJECT;
  nameField = NAME_FIELD;
  contactField = CONTACT_FIELD;
  productRegistrationField = PRODUCT_REGISTRATION_FIELD;
  warrantyField = WARRANTY_FIELD;
  serviceTypeField = SERVICE_TYPE_FIELD;
  requestDateField = REQUEST_DATE_FIELD;
  serviceStatusField = SERVICE_STATUS_FIELD;
  serviceLocationField = SERVICE_LOCATION_FIELD;
  issueDescriptionField = ISSUE_DESCRIPTION_FIELD;
  assignedTechnicianField = ASSIGNED_TECHNICIAN_FIELD;
  defaultStatus = "New";
  objectLinks = OBJECT_LINKS;
  requests;
  error;
  wiredRequestsResult;
  showCreateForm = false;
  formErrorMessage;

  @wire(getOpenServiceRequests)
  wiredRequests(result) {
    this.wiredRequestsResult = result;
    const { data, error } = result;

    if (data) {
      this.requests = data.map((request) => ({
        ...request,
        statusClass: STATUS_CLASSES[request.status] || "status-badge"
      }));
      this.error = undefined;
    } else if (error) {
      this.requests = undefined;
      this.error = error;
    }
  }

  get hasRequests() {
    return Boolean(this.requests && this.requests.length);
  }

  get isEmpty() {
    return Array.isArray(this.requests) && this.requests.length === 0;
  }

  get isLoading() {
    return !this.requests && !this.error;
  }

  get requestCountLabel() {
    const requestCount = this.requests ? this.requests.length : 0;
    return `Showing ${requestCount} oldest open ${requestCount === 1 ? "request" : "requests"}`;
  }

  get errorMessage() {
    if (!this.error) {
      return undefined;
    }

    return getErrorMessage(
      this.error,
      "Open service requests could not be loaded."
    );
  }

  handleObjectNavigation(event) {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: event.currentTarget.dataset.objectApiName,
        actionName: "list"
      }
    });
  }

  handleOpenCreateForm() {
    this.formErrorMessage = undefined;
    this.showCreateForm = true;
  }

  handleCloseCreateForm() {
    this.showCreateForm = false;
    this.formErrorMessage = undefined;
  }

  handleFormError(event) {
    this.formErrorMessage = getErrorMessage(
      event.detail,
      "The service request could not be saved."
    );
  }

  async handleFormSuccess(event) {
    const fields = event.detail && event.detail.fields;
    const requestName =
      fields && fields.Name && fields.Name.value
        ? fields.Name.value
        : "Service request";

    this.showCreateForm = false;
    this.formErrorMessage = undefined;
    this.dispatchEvent(
      new ShowToastEvent({
        title: "Request created",
        message: `${requestName} was added successfully.`,
        variant: "success"
      })
    );

    try {
      const refreshJobs = [];
      if (this.wiredRequestsResult) {
        refreshJobs.push(refreshApex(this.wiredRequestsResult));
      }
      await Promise.all(refreshJobs);
    } catch (error) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: "Queue refresh failed",
          message: getErrorMessage(
            error,
            "The request was saved, but the queue could not be refreshed."
          ),
          variant: "warning"
        })
      );
    }
  }
}

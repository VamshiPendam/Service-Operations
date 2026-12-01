import { createElement } from "@lwc/engine-dom";
jest.mock(
  "lightning/navigation",
  () => {
    const Navigate = Symbol("Navigate");
    const mockNavigate = jest.fn();
    const NavigationMixin = (Base) =>
      class extends Base {
        [Navigate](pageReference) {
          mockNavigate(pageReference);
        }
      };
    NavigationMixin.Navigate = Navigate;
    return { NavigationMixin, mockNavigate };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/WarrantyWiseDashboardController.getOpenServiceRequests",
  () => {
    const {
      createApexTestWireAdapter: createWireAdapter
    } = require("@salesforce/sfdx-lwc-jest");
    return { default: createWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
import getOpenServiceRequests from "@salesforce/apex/WarrantyWiseDashboardController.getOpenServiceRequests";
import { mockNavigate } from "lightning/navigation";
import ServiceRequestQueue from "c/serviceRequestQueue";

const flushPromises = () => Promise.resolve();

describe("c-service-request-queue", () => {
  afterEach(() => {
    mockNavigate.mockClear();
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders request details and object navigation shortcuts", async () => {
    const element = createElement("c-service-request-queue", {
      is: ServiceRequestQueue
    });
    document.body.appendChild(element);

    getOpenServiceRequests.emit([
      {
        requestId: "a01000000000001AAA",
        requestName: "Request 1001",
        status: "Waiting for Parts",
        serviceType: "Repair",
        customerName: "Ava Patel",
        technicianName: "Unassigned",
        requestDate: "Nov 28, 2026"
      }
    ]);
    await flushPromises();

    expect(element.shadowRoot.textContent).toContain("Request 1001");
    expect(element.shadowRoot.textContent).toContain("Ava Patel");
    expect(element.shadowRoot.textContent).toContain("Waiting for Parts");
    expect(element.shadowRoot.querySelector(".insight-panel")).toBeNull();
    expect(
      element.shadowRoot.querySelectorAll(".object-link-card")
    ).toHaveLength(7);
  });

  it("opens a service request intake form", async () => {
    const element = createElement("c-service-request-queue", {
      is: ServiceRequestQueue
    });
    document.body.appendChild(element);

    element.shadowRoot
      .querySelector(".queue-header-main lightning-button")
      .dispatchEvent(
        new CustomEvent("click", { bubbles: true, composed: true })
      );
    await flushPromises();

    expect(element.shadowRoot.querySelector('[role="dialog"]')).not.toBeNull();
    expect(
      element.shadowRoot.querySelectorAll("lightning-input-field")
    ).toHaveLength(10);
  });

  it("navigates to the spare parts list page", () => {
    const element = createElement("c-service-request-queue", {
      is: ServiceRequestQueue
    });
    document.body.appendChild(element);

    element.shadowRoot
      .querySelector('button[data-object-api-name="Spare_Part__c"]')
      .dispatchEvent(
        new CustomEvent("click", { bubbles: true, composed: true })
      );

    expect(mockNavigate).toHaveBeenCalledWith({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "Spare_Part__c",
        actionName: "list"
      }
    });
  });

  it("shows an empty state when there are no open requests", async () => {
    const element = createElement("c-service-request-queue", {
      is: ServiceRequestQueue
    });
    document.body.appendChild(element);

    getOpenServiceRequests.emit([]);
    await flushPromises();

    expect(element.shadowRoot.textContent).toContain("All caught up");
  });
});

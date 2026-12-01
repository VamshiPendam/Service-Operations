import { createElement } from "@lwc/engine-dom";
jest.mock(
  "@salesforce/apex/WarrantyWiseDashboardController.getDashboardMetrics",
  () => {
    const {
      createApexTestWireAdapter: createWireAdapter
    } = require("@salesforce/sfdx-lwc-jest");
    return { default: createWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/WarrantyWiseDashboardController.getAvailableProducts",
  () => {
    const {
      createApexTestWireAdapter: createWireAdapter
    } = require("@salesforce/sfdx-lwc-jest");
    return { default: createWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/WarrantyWiseDashboardController.getExpiringProducts",
  () => {
    const {
      createApexTestWireAdapter: createWireAdapter
    } = require("@salesforce/sfdx-lwc-jest");
    return { default: createWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
import getDashboardMetrics from "@salesforce/apex/WarrantyWiseDashboardController.getDashboardMetrics";
import getAvailableProducts from "@salesforce/apex/WarrantyWiseDashboardController.getAvailableProducts";
import getExpiringProducts from "@salesforce/apex/WarrantyWiseDashboardController.getExpiringProducts";
import WarrantyWiseHome from "c/warrantyWiseHome";

const flushPromises = () => Promise.resolve();

describe("c-warranty-wise-home", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders unique workforce and inventory metrics without navigation", async () => {
    const element = createElement("c-warranty-wise-home", {
      is: WarrantyWiseHome
    });
    document.body.appendChild(element);

    getDashboardMetrics.emit({
      totalTechnicians: 12,
      availableTechnicians: 5,
      busyTechnicians: 4,
      unavailableTechnicians: 2,
      todayAppointments: 3,
      availableSpareParts: 18,
      lowStockParts: 4,
      outOfStockParts: 2
    });
    getAvailableProducts.emit([]);
    getExpiringProducts.emit([]);
    await flushPromises();

    expect(element.shadowRoot.querySelectorAll(".metric-card")).toHaveLength(8);
    expect(element.shadowRoot.textContent).toContain("12");
    expect(element.shadowRoot.textContent).toContain("Available spare parts");
    expect(element.shadowRoot.textContent).toContain("Out-of-stock parts");
    const operationLabels = Array.from(
      element.shadowRoot.querySelectorAll(".operations-section .metric-card h3")
    ).map((heading) => heading.textContent);
    expect(operationLabels).not.toContain("Open requests");
    expect(operationLabels).not.toContain("Active warranties");
    expect(element.shadowRoot.querySelectorAll(".watch-empty")).toHaveLength(2);
    expect(element.shadowRoot.querySelector(".hero")).toBeNull();
    expect(
      element.shadowRoot.querySelector("c-service-request-queue")
    ).toBeNull();
    expect(element.shadowRoot.querySelector("button")).toBeNull();
    expect(element.shadowRoot.querySelector("lightning-button")).toBeNull();
  });

  it("renders active products and warranties nearing expiry", async () => {
    const element = createElement("c-warranty-wise-home", {
      is: WarrantyWiseHome
    });
    document.body.appendChild(element);

    getAvailableProducts.emit([
      {
        recordId: "product-1",
        productName: "Refrigerator",
        productCategory: "Home Appliance",
        serialNumber: "SER123456",
        customerName: "Ava Patel",
        status: "Active"
      }
    ]);
    getExpiringProducts.emit([
      {
        recordId: "warranty-1",
        productName: "Refrigerator",
        productCategory: "Home Appliance",
        customerName: "Ava Patel",
        warrantyEndDate: "2026-03-20",
        daysUntilExpiry: 5
      }
    ]);
    await flushPromises();

    expect(element.shadowRoot.textContent).toContain("SER123456");
    expect(element.shadowRoot.textContent).toContain("Ava Patel");
    expect(element.shadowRoot.textContent).toContain("Expires in 5 days");
    expect(element.shadowRoot.querySelector(".expiry-urgent")).not.toBeNull();
  });

  it("shows a dashboard error when metrics cannot be loaded", async () => {
    const element = createElement("c-warranty-wise-home", {
      is: WarrantyWiseHome
    });
    document.body.appendChild(element);

    getDashboardMetrics.error({ message: "Dashboard access denied" });
    await flushPromises();

    expect(
      element.shadowRoot.querySelector('[role="alert"]').textContent
    ).toContain("Dashboard access denied");
  });

  it("shows independent errors for product and warranty lists", async () => {
    const element = createElement("c-warranty-wise-home", {
      is: WarrantyWiseHome
    });
    document.body.appendChild(element);

    getAvailableProducts.error({ message: "Products unavailable" });
    getExpiringProducts.error({ message: "Warranty data unavailable" });
    await flushPromises();

    expect(element.shadowRoot.textContent).toContain("Products unavailable");
    expect(element.shadowRoot.textContent).toContain(
      "Warranty data unavailable"
    );
    expect(element.shadowRoot.querySelectorAll(".watch-error")).toHaveLength(2);
  });
});

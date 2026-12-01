import { LightningElement, wire } from "lwc";
import getDashboardMetrics from "@salesforce/apex/WarrantyWiseDashboardController.getDashboardMetrics";
import getAvailableProducts from "@salesforce/apex/WarrantyWiseDashboardController.getAvailableProducts";
import getExpiringProducts from "@salesforce/apex/WarrantyWiseDashboardController.getExpiringProducts";

function getErrorMessage(error, fallback) {
  if (Array.isArray(error.body)) {
    return error.body.map((item) => item.message).join(", ");
  }

  if (error.body && error.body.message) {
    return error.body.message;
  }

  return error.message || fallback;
}

export default class WarrantyWiseHome extends LightningElement {
  metrics;
  error;
  availableProducts = [];
  availableProductsLoaded = false;
  availableProductsError;
  expiringProducts = [];
  expiringProductsLoaded = false;
  expiringProductsError;

  @wire(getDashboardMetrics)
  wiredMetrics({ data, error }) {
    if (data) {
      this.metrics = data;
      this.error = undefined;
    } else if (error) {
      this.metrics = undefined;
      this.error = error;
    }
  }

  @wire(getAvailableProducts)
  wiredAvailableProducts({ data, error }) {
    if (data) {
      this.availableProducts = data;
      this.availableProductsLoaded = true;
      this.availableProductsError = undefined;
    } else if (error) {
      this.availableProducts = [];
      this.availableProductsLoaded = true;
      this.availableProductsError = error;
    }
  }

  @wire(getExpiringProducts)
  wiredExpiringProducts({ data, error }) {
    if (data) {
      this.expiringProducts = data.map((product) => ({
        ...product,
        expiryLabel:
          product.daysUntilExpiry === 0
            ? "Expires today"
            : `Expires in ${product.daysUntilExpiry} days`,
        expiryClass:
          product.daysUntilExpiry <= 7
            ? "expiry-status expiry-urgent"
            : "expiry-status"
      }));
      this.expiringProductsLoaded = true;
      this.expiringProductsError = undefined;
    } else if (error) {
      this.expiringProducts = [];
      this.expiringProductsLoaded = true;
      this.expiringProductsError = error;
    }
  }

  get hasMetrics() {
    return Boolean(this.metrics);
  }

  get isLoading() {
    return !this.metrics && !this.error;
  }

  get errorMessage() {
    if (!this.error) {
      return undefined;
    }

    return getErrorMessage(
      this.error,
      "Dashboard metrics could not be loaded."
    );
  }

  get availableProductsLoading() {
    return !this.availableProductsLoaded && !this.availableProductsError;
  }

  get availableProductsErrorMessage() {
    return this.availableProductsError
      ? getErrorMessage(
          this.availableProductsError,
          "Available products could not be loaded."
        )
      : undefined;
  }

  get hasAvailableProducts() {
    return this.availableProducts.length > 0;
  }

  get availableProductsEmpty() {
    return (
      this.availableProductsLoaded &&
      !this.availableProductsError &&
      this.availableProducts.length === 0
    );
  }

  get availableProductCount() {
    return this.availableProducts.length;
  }

  get expiringProductsLoading() {
    return !this.expiringProductsLoaded && !this.expiringProductsError;
  }

  get expiringProductsErrorMessage() {
    return this.expiringProductsError
      ? getErrorMessage(
          this.expiringProductsError,
          "Expiring warranties could not be loaded."
        )
      : undefined;
  }

  get hasExpiringProducts() {
    return this.expiringProducts.length > 0;
  }

  get expiringProductsEmpty() {
    return (
      this.expiringProductsLoaded &&
      !this.expiringProductsError &&
      this.expiringProducts.length === 0
    );
  }

  get expiringProductCount() {
    return this.expiringProducts.length;
  }

  get technicianCards() {
    if (!this.metrics) {
      return [];
    }

    return [
      {
        label: "Total technicians",
        value: this.metrics.totalTechnicians,
        caption: "Across your service team",
        icon: "standard:people",
        cardClass: "metric-card accent-blue"
      },
      {
        label: "Available now",
        value: this.metrics.availableTechnicians,
        caption: "Ready for new service work",
        icon: "utility:check",
        cardClass: "metric-card accent-green"
      },
      {
        label: "Busy",
        value: this.metrics.busyTechnicians,
        caption: "Currently assigned or working",
        icon: "utility:clock",
        cardClass: "metric-card accent-orange"
      },
      {
        label: "Unavailable",
        value: this.metrics.unavailableTechnicians,
        caption: "Not currently available",
        icon: "utility:block_visitor",
        cardClass: "metric-card accent-purple"
      }
    ];
  }

  get operationCards() {
    if (!this.metrics) {
      return [];
    }

    return [
      {
        label: "Today's appointments",
        value: this.metrics.todayAppointments,
        caption: "Scheduled for today",
        icon: "standard:service_appointment",
        cardClass: "metric-card accent-orange"
      },
      {
        label: "Available spare parts",
        value: this.metrics.availableSpareParts,
        caption: "Ready for service work",
        icon: "standard:product",
        cardClass: "metric-card accent-green"
      },
      {
        label: "Low-stock parts",
        value: this.metrics.lowStockParts,
        caption: "Below their reorder level",
        icon: "utility:warning",
        cardClass: "metric-card accent-orange"
      },
      {
        label: "Out-of-stock parts",
        value: this.metrics.outOfStockParts,
        caption: "Need replenishment",
        icon: "utility:block_visitor",
        cardClass: "metric-card accent-purple"
      }
    ];
  }
}

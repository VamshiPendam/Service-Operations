import { createElement } from "@lwc/engine-dom";
import WarrantyWisePlatformHeader from "c/warrantyWisePlatformHeader";

describe("c-warranty-wise-platform-header", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("renders the platform name, title, description, and capabilities", () => {
    const element = createElement("c-warranty-wise-platform-header", {
      is: WarrantyWisePlatformHeader
    });
    document.body.appendChild(element);

    expect(element.shadowRoot.querySelector(".brand-name").textContent).toBe(
      "Service Operations"
    );
    expect(
      element.shadowRoot
        .querySelector("h1")
        .textContent.replace(/\s+/g, " ")
        .trim()
    ).toBe("Integrated Product Warranty and Service Operations Platform");
    expect(
      element.shadowRoot.querySelector(".header-description").textContent
    ).toContain("product registrations, warranty coverage");
    expect(
      element.shadowRoot.querySelectorAll(".capability-item")
    ).toHaveLength(3);
  });
});

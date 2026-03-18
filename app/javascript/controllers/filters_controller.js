import { Controller } from "@hotwired/stimulus"

// Auto-submit les selects, garde la search manuelle (Enter)
export default class extends Controller {
  static targets = ["form", "search"]

  connect() {
    this.formTarget.querySelectorAll("select").forEach(select => {
      select.addEventListener("change", () => this.submit())
    })
  }

  submit() {
    this.formTarget.requestSubmit()
  }

  // Soumet la search sur Enter uniquement
  searchKeydown(event) {
    if (event.key === "Enter") this.submit()
  }
}

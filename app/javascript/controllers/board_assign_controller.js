import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form"]

  toggle(e) {
    e.preventDefault()
    e.stopPropagation()
    this.formTarget.classList.toggle("hidden")
    if (!this.formTarget.classList.contains("hidden")) {
      this.formTarget.querySelector("select")?.focus()
    }
  }
}

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form"]

  toggleEdit() {
    this.formTarget.classList.toggle("hidden")
  }
}

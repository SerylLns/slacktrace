import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["modal", "form", "textarea", "user", "ticketLink"]

  open(event) {
    event.stopPropagation()
    const btn = event.currentTarget
    this.formTarget.action = btn.dataset.replyUrl
    this.userTarget.textContent = btn.dataset.ticketUser
    this.ticketLinkTarget.href = btn.dataset.ticketUrl
    this.textareaTarget.value = ""
    this.modalTarget.classList.remove("hidden")
    this.textareaTarget.focus()
  }

  close() {
    this.modalTarget.classList.add("hidden")
  }

  closeOnBackdrop(event) {
    if (event.target === this.modalTarget) this.close()
  }

  closeOnEsc(event) {
    if (event.key === "Escape") this.close()
  }
}

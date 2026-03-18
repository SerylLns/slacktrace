import { Controller } from "@hotwired/stimulus"

const SKIP_TAGS = ["INPUT", "TEXTAREA", "SELECT"]

export default class extends Controller {
  static values = { prevUrl: String, nextUrl: String }

  connect() {
    this._handler = this._onKeydown.bind(this)
    document.addEventListener("keydown", this._handler)
  }

  disconnect() {
    document.removeEventListener("keydown", this._handler)
  }

  _onKeydown(e) {
    if (SKIP_TAGS.includes(e.target.tagName)) return
    if (e.metaKey || e.ctrlKey || e.altKey) return

    switch (e.key) {
      case "j":
        if (this.nextUrlValue) { e.preventDefault(); window.location = this.nextUrlValue }
        break
      case "k":
        if (this.prevUrlValue) { e.preventDefault(); window.location = this.prevUrlValue }
        break
      case "r":
        e.preventDefault()
        document.querySelector("textarea[name='text']")?.focus()
        break
      case "b":
        e.preventDefault()
        window.location = "/tickets"
        break
    }
  }
}

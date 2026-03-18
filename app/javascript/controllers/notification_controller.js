import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { title: String, body: String }

  connect() {
    this.requestBrowserNotification()
    this.autoRemove()
  }

  requestBrowserNotification() {
    if (!("Notification" in window)) return

    if (Notification.permission === "granted") {
      new Notification(this.titleValue, { body: this.bodyValue })
    } else if (Notification.permission !== "denied") {
      Notification.requestPermission().then(permission => {
        if (permission === "granted") {
          new Notification(this.titleValue, { body: this.bodyValue })
        }
      })
    }
  }

  autoRemove() {
    setTimeout(() => {
      this.element.classList.add("opacity-0", "transition-opacity", "duration-500")
      setTimeout(() => this.element.remove(), 500)
    }, 5000)
  }
}

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "result", "tags", "error"]
  static values  = { url: String }

  async run() {
    const text = this.inputTarget.value.trim()
    if (!text) return

    this.tagsTarget.innerHTML = '<span class="text-xs text-muted-foreground animate-pulse">Génération en cours...</span>'
    this.resultTarget.classList.remove("hidden")
    this.errorTarget.classList.add("hidden")

    try {
      const res = await fetch(this.urlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content
        },
        body: JSON.stringify({ text })
      })

      const data = await res.json()

      if (data.error) {
        this.errorTarget.classList.remove("hidden")
        this.errorTarget.querySelector("p").textContent = data.error
        this.tagsTarget.innerHTML = ""
        return
      }

      this.tagsTarget.innerHTML = data.tags.map(tag =>
        `<span class="inline-flex items-center px-2.5 py-1 rounded-full text-sm bg-primary/10 text-primary font-medium">#${tag}</span>`
      ).join("")
    } catch (e) {
      this.errorTarget.classList.remove("hidden")
      this.errorTarget.querySelector("p").textContent = "Erreur réseau"
      this.tagsTarget.innerHTML = ""
    }
  }
}

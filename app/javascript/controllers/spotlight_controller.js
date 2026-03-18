import { Controller } from "@hotwired/stimulus"

const STATUS_LABELS = { open: "Ouvert", in_progress: "En cours", resolved: "Résolu", ignored: "Ignoré", pending_info: "En attente" }
const PRIORITY_LABELS = { high: "↑ High", medium: "→ Medium", low: "↓ Low", uncategorized: "?" }

export default class extends Controller {
  static targets = ["backdrop", "modal", "input", "results"]

  connect() {
    this._currentIndex = -1
    this._keyHandler = (e) => {
      if ((e.metaKey || e.ctrlKey) && e.key === "k") {
        e.preventDefault()
        this.open()
      }
      if (e.key === "Escape") this.close()
    }
    document.addEventListener("keydown", this._keyHandler)
  }

  disconnect() {
    document.removeEventListener("keydown", this._keyHandler)
  }

  open(e) {
    if (e?.preventDefault) e.preventDefault()
    this.backdropTarget.classList.remove("hidden")
    this.modalTarget.classList.remove("hidden")
    this.inputTarget.value = ""
    this.inputTarget.focus()
    this._renderEmpty()
    this._currentIndex = -1
  }

  close() {
    this.backdropTarget.classList.add("hidden")
    this.modalTarget.classList.add("hidden")
  }

  search() {
    clearTimeout(this._debounce)
    this._debounce = setTimeout(() => this._doSearch(), 220)
  }

  async _doSearch() {
    const q = this.inputTarget.value.trim()
    if (q.length < 2) { this._renderEmpty(); return }

    this._abortController?.abort()
    this._abortController = new AbortController()

    try {
      const res = await fetch(`/tickets/search?q=${encodeURIComponent(q)}`, {
        headers: { "Accept": "application/json" },
        signal: this._abortController.signal
      })
      const tickets = await res.json()
      this._renderResults(tickets)
      this._currentIndex = -1
    } catch (e) {
      if (e.name !== "AbortError") throw e
    }
  }

  navigate(e) {
    const items = this.resultsTarget.querySelectorAll("a[data-result]")
    if (!items.length) return

    if (e.key === "ArrowDown") {
      e.preventDefault()
      this._currentIndex = Math.min(this._currentIndex + 1, items.length - 1)
    } else if (e.key === "ArrowUp") {
      e.preventDefault()
      this._currentIndex = Math.max(this._currentIndex - 1, 0)
    } else if (e.key === "Enter" && this._currentIndex >= 0) {
      e.preventDefault()
      items[this._currentIndex].click()
      return
    }

    items.forEach((item, i) => item.classList.toggle("bg-muted/50", i === this._currentIndex))
    items[this._currentIndex]?.scrollIntoView({ block: "nearest" })
  }

  _renderEmpty() {
    this.resultsTarget.innerHTML = `<p class="px-4 py-8 text-center text-sm text-muted-foreground">Tapez pour rechercher...</p>`
  }

  _renderResults(tickets) {
    if (!tickets.length) {
      this.resultsTarget.innerHTML = `<p class="px-4 py-8 text-center text-sm text-muted-foreground">Aucun résultat.</p>`
      return
    }

    this.resultsTarget.innerHTML = tickets.map(t => `
      <a href="${t.url}" data-result class="flex items-center gap-3 px-4 py-3 hover:bg-muted/50 transition-colors cursor-pointer">
        <div class="flex-1 min-w-0">
          <div class="flex items-center gap-2 mb-0.5 flex-wrap">
            <span class="text-sm font-medium text-foreground">${t.user_name}</span>
            ${t.client ? `<span class="text-xs font-medium text-foreground/70">${t.client}</span>` : ""}
            ${t.channel_name ? `<span class="text-xs text-muted-foreground">#${t.channel_name}</span>` : ""}
          </div>
          <p class="text-xs text-muted-foreground truncate">${t.text || ""}</p>
          ${t.assigned_to ? `<p class="text-xs text-muted-foreground/60 mt-0.5">👤 ${t.assigned_to}</p>` : ""}
        </div>
        <div class="flex items-center gap-1.5 shrink-0 flex-wrap justify-end">
          ${(t.tags || []).slice(0, 2).map(tag => `<span class="text-xs px-1.5 py-0.5 rounded-full bg-primary/10 text-primary">#${tag}</span>`).join("")}
          <span class="text-xs text-muted-foreground">${STATUS_LABELS[t.status] || t.status}</span>
        </div>
      </a>
    `).join("")
  }
}

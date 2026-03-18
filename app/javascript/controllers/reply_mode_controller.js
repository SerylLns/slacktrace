import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["internalField", "publicBtn", "internalBtn", "hint", "textarea"]

  setPublic() {
    this.internalFieldTarget.value = "false"
    this.publicBtnTarget.classList.add("bg-primary", "text-primary-foreground")
    this.publicBtnTarget.classList.remove("text-muted-foreground", "hover:bg-muted")
    this.internalBtnTarget.classList.remove("bg-amber-500/20", "text-amber-400")
    this.internalBtnTarget.classList.add("text-muted-foreground", "hover:bg-muted")
    this.hintTarget.textContent = `Posté en tant que bot avec signature *${this.element.dataset.agentName || "vous"}*`
    this.textareaTarget.placeholder = "Votre réponse..."
  }

  setInternal() {
    this.internalFieldTarget.value = "true"
    this.internalBtnTarget.classList.add("bg-amber-500/20", "text-amber-400")
    this.internalBtnTarget.classList.remove("text-muted-foreground", "hover:bg-muted")
    this.publicBtnTarget.classList.remove("bg-primary", "text-primary-foreground")
    this.publicBtnTarget.classList.add("text-muted-foreground", "hover:bg-muted")
    this.hintTarget.textContent = "🔒 Non visible sur Slack — visible uniquement par les agents"
    this.textareaTarget.placeholder = "Note interne (non visible sur Slack)..."
  }
}

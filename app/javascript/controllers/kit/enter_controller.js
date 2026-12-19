import { Controller } from "@hotwired/stimulus"

const ENTER_SUBMIT_TYPES = new Set(["text", "number", "search", "url", "tel", "email", "password", ""])

export default class extends Controller {
  connect() {
    this.onKey = (event) => this.stop(event)
    this.element.addEventListener("keydown", this.onKey, true)
  }

  disconnect() {
    this.element.removeEventListener("keydown", this.onKey, true)
  }

  // Enter on a text-shaped input would submit the whole form mid-thought —
  // stop it. The textarea keeps its newline; buttons, selects and every
  // other key behave natively.
  stop(event) {
    const target = event.target

    if (event.key === "Enter" && target instanceof HTMLInputElement && ENTER_SUBMIT_TYPES.has(target.type)) {
      event.preventDefault()
    }
  }
}

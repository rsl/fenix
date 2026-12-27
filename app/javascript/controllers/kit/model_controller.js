import { Controller } from "@hotwired/stimulus"

// The model switch: changing the model select is a page visit, not a draft
// edit — the server applies the picked model and resets the sampler tail
// on the GET, so the presets never cross to the client. The capture-phase
// listeners run before the draft saver's bubbling listeners and cancel its
// pending timer, so no stale draft PATCH rides the navigation.
export default class extends Controller {
  connect() {
    this.onModelEvent = (event) => this.handle(event)
    this.element.addEventListener("change", this.onModelEvent, true)
    this.element.addEventListener("input", this.onModelEvent, true)
  }

  disconnect() {
    this.element.removeEventListener("change", this.onModelEvent, true)
    this.element.removeEventListener("input", this.onModelEvent, true)
  }

  handle(event) {
    const select = event.target
    if (!(select instanceof HTMLSelectElement) || select.name !== "model") return

    event.stopPropagation()
    if (event.type !== "change") return

    this.application.getControllerForElementAndIdentifier(this.element, "kit--draft")?.discard()
    const url = new URL(window.location.href)
    url.searchParams.set("model", select.value)
    window.Turbo.visit(url.toString())
  }
}

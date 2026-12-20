import { Controller } from "@hotwired/stimulus"

// The clipboard chip's behavior: write the cargo to the clipboard (with
// an execCommand fallback for non-secure contexts) and announce the beat
// on the chip's own label for a moment before restoring it.
export default class extends Controller {
  static values = { text: String }

  connect() {
    this.originalLabel = null
    this.restoreTimer = null
  }

  disconnect() {
    clearTimeout(this.restoreTimer)
  }

  async copy() {
    await this.write(this.textValue)
    this.announce()
  }

  async write(text) {
    try {
      await navigator.clipboard.writeText(text)
    } catch {
      this.fallbackWrite(text)
    }
  }

  // Fixed, invisible textarea — the pre-clipboard-API path for plain HTTP.
  fallbackWrite(text) {
    const area = document.createElement("textarea")
    area.value = text
    area.setAttribute("readonly", "")
    area.style.position = "fixed"
    area.style.opacity = "0"
    document.body.appendChild(area)
    area.select()
    document.execCommand("copy")
    area.remove()
  }

  announce() {
    if (this.originalLabel === null) this.originalLabel = this.element.textContent

    clearTimeout(this.restoreTimer)
    this.element.textContent = "Copied"
    this.restoreTimer = setTimeout(() => {
      this.element.textContent = this.originalLabel
      this.restoreTimer = null
    }, 1200)
  }
}

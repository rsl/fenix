import { Controller } from "@hotwired/stimulus"
import { writeCookie } from "controllers/cookies"

const PANEL_URL = "/t2i/loras/picker"

// The add-LoRA picker's behavior: fetch the panel fragment on open and on
// folder pick, swap it into the dialog, and paint the In Mix / added
// states from the form's current cells — In Mix means active (checkbox
// checked), while every cell already on the form is tracked separately so
// a pre-existing off cell returns to off when un-tapped. Taps add and
// remove LoRAs live to the list controller via the add/remove events —
// the sheet stays open for a multi-add pass. The last opened folder is
// remembered in the kit_lora_folder cookie, which the server reads when
// no folder param is sent; picking "all loras" blanks the cookie. Every
// fetch carries the form's current model select value alongside the folder
// param — the library is per model.
export default class extends Controller {
  static targets = ["dialog"]

  connect() {
    this.snapshot = new Set()
    this.existingCells = new Set()
    this.addedThisPass = new Set()
  }

  async open() {
    this.dialogTarget.showModal()
    this.snapshot = this.mixNames()
    this.existingCells = this.existingNames()
    this.addedThisPass = new Set()
    await this.load("")
  }

  maybeClose(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  close() {
    this.dialogTarget.close()
  }

  async pickFolder(event) {
    const folder = event.currentTarget.dataset.folder || ""

    writeCookie("kit_lora_folder", folder)
    await this.load(folder)
  }

  // The panel follows the form's current model select — the server-scoped
  // library is per model, and an absent select degrades to the server's
  // krea_2 fallback.
  async load(folder) {
    const params = new URLSearchParams()
    if (folder) params.set("folder", folder)
    const model = this.currentModel()
    if (model) params.set("model", model)
    const query = params.toString()
    const url = query ? `${ PANEL_URL }?${ query }` : PANEL_URL

    let response
    try {
      response = await fetch(url, { headers: { Accept: "text/html" } })
    } catch {
      this.showUnreachable()
      return
    }

    if (!response.ok) {
      this.showUnreachable()
      return
    }

    this.dialogTarget.innerHTML = await response.text()
    this.syncMixState()
    this.updateCount()
  }

  currentModel() {
    return this.element.closest("form")?.querySelector('select[name="model"]')?.value || ""
  }

  // Built with DOM APIs, never an innerHTML string.
  showUnreachable() {
    const empty = document.createElement("p")
    empty.className = "kit-lora-picker-empty"
    empty.textContent = "Library unreachable — is the box up?"
    this.dialogTarget.replaceChildren(empty)
  }

  tap(event) {
    const tile = event.currentTarget
    const name = tile.dataset.loraName

    if (!this.snapshot.has(name) && !this.addedThisPass.has(name)) {
      this.addedThisPass.add(name)
      this.dispatch("add", { detail: { name } })
      tile.classList.add("is-added")
      this.updateCount()
    } else if (this.addedThisPass.has(name)) {
      this.addedThisPass.delete(name)
      this.dispatch("remove", { detail: { name, restore: this.existingCells.has(name) } })
      tile.classList.remove("is-added")
      this.updateCount()
    }
  }

  syncMixState() {
    this.dialogTarget.querySelectorAll(".kit-lora-picker-tile").forEach((tile) => {
      const name = tile.dataset.loraName
      tile.classList.toggle("is-in-mix", this.snapshot.has(name))
      tile.classList.toggle("is-added", !this.snapshot.has(name) && this.addedThisPass.has(name))
    })
  }

  updateCount() {
    const count = this.dialogTarget.querySelector(".kit-lora-picker-count")
    if (!count) return

    count.textContent = this.addedThisPass.size ? `${ this.addedThisPass.size } added this pass` : ""
  }

  // The active mix: only cells whose checkbox is checked paint "In Mix".
  mixNames() {
    return new Set(
      this.listCells()
        .filter((cell) => cell.querySelector('input[type="checkbox"]').checked)
        .map((cell) => cell.getAttribute("data-kit--lora-cell-name-value"))
    )
  }

  // Every cell already on the form, active or off — a removed cell that
  // existed before the pass returns to off instead of being deleted.
  existingNames() {
    return new Set(
      this.listCells().map((cell) => cell.getAttribute("data-kit--lora-cell-name-value"))
    )
  }

  listCells() {
    const list = this.element.closest(".kit-lora-list")
    if (!list) return []

    return Array.from(list.querySelectorAll("[data-kit--lora-cell-name-value]"))
  }
}

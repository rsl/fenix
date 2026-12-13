import { Controller } from "@hotwired/stimulus"

// The loose-LoRA list's behavior: adding a cell from the library select,
// and re-syncing the trigger chips whenever the set of active entries
// changes — by toggle, by add, or by a cell's gated removal. The markup
// and field names are LoraList/LoraChipCell's; the trigger block is
// rebuilt from the words value, never hand-edited.
export default class extends Controller {
  static targets = ["rows", "addSelect", "triggers"]

  static values = { options: Array, words: Object }

  connect() {
    // The active checkboxes' change events bubble out of the cells —
    // overhearing them here is the active-set signal. The removed
    // dispatch is the cell's gated exit.
    this.onActiveChange = (event) => {
      if (event.target.matches('input[name$="[active]"]')) this.syncTriggers()
    }
    this.onCellRemoved = () => this.syncTriggers()
    this.element.addEventListener("change", this.onActiveChange)
    this.element.addEventListener("kit--lora-cell:removed", this.onCellRemoved)
  }

  disconnect() {
    this.element.removeEventListener("change", this.onActiveChange)
    this.element.removeEventListener("kit--lora-cell:removed", this.onCellRemoved)
  }

  add() {
    const name = this.addSelectTarget.value

    if (!name || this.hasCell(name)) return

    this.rowsTarget.insertAdjacentHTML("beforeend", this.cellHtml(name))
    this.syncTriggers()
  }

  // A trigger toggle changes nothing the chips depend on — the rebuild
  // is a no-op — but the action must exist, and the sync preserves the
  // checked set either way.
  triggersChanged() {
    this.syncTriggers()
  }

  syncTriggers() {
    // Without the words value there is nothing to recompute from — the
    // server-rendered chips stay exactly as rendered (degraded mode
    // until LoraList emits kit__lora_list_words_value).
    if (Object.keys(this.wordsValue).length === 0) return

    const checked = this.checkedPhrases()

    if (this.hasTriggersTarget) this.triggersTarget.remove()

    const phrases = this.activePhrases()
    if (phrases.length === 0) return

    const container = document.createElement("div")
    container.className = "kit-lora-triggers"
    container.setAttribute("data-kit--lora-list-target", "triggers")

    phrases.forEach((phrase) => container.appendChild(this.triggerChip(phrase, checked.has(phrase))))
    this.element.appendChild(container)
  }

  checkedPhrases() {
    if (!this.hasTriggersTarget) return new Set()

    return new Set(Array.from(this.triggersTarget.querySelectorAll("input:checked")).map((input) => input.value))
  }

  // Every trained phrase of the currently-active entries, in row order,
  // deduplicated — the server's own rule.
  activePhrases() {
    const phrases = []

    this.cells().forEach((cell) => {
      if (!cell.querySelector('input[type="checkbox"]').checked) return

      const words = this.wordsValue[cell.getAttribute("data-kit--lora-cell-name-value")] || []

      words.forEach((phrase) => {
        if (!phrases.includes(phrase)) phrases.push(phrase)
      })
    })
    return phrases
  }

  triggerChip(phrase, on) {
    const label = document.createElement("label")
    label.className = "kit-lora-trigger"

    const input = document.createElement("input")
    input.type = "checkbox"
    input.name = "triggers[]"
    input.value = phrase
    input.checked = on
    input.setAttribute("data-action", "change->kit--lora-list#triggersChanged")

    const text = document.createElement("span")
    text.textContent = phrase

    label.appendChild(input)
    label.appendChild(text)
    return label
  }

  cells() {
    return Array.from(this.rowsTarget.querySelectorAll("[data-kit--lora-cell-name-value]"))
  }

  hasCell(name) {
    return this.cells().some((cell) => cell.getAttribute("data-kit--lora-cell-name-value") === name)
  }

  // The cell LoraChipCell renders, duplicated for the client add: same
  // classes, same targets and actions, same loras[NAME][…] field names.
  // New rows start active at strength 1.
  cellHtml(name) {
    const display = this.displayFor(name)
    const id = `lora_${name}`
    const segments = Array.from({ length: 10 }, () =>
      '<span class="kit-meter-seg" data-kit--lora-cell-target="segment" data-action="click->kit--lora-cell#pick"></span>',
    ).join("")

    return `
      <div class="kit-lora-cell" data-controller="kit--lora-cell" data-kit--lora-cell-name-value="${name}">
        <input type="checkbox" name="loras[${name}][active]" id="${id}_active" value="true" checked
          class="kit-lora-cell-active" aria-label="${display} active"
          data-kit--lora-cell-target="active" data-action="change->kit--lora-cell#toggle">
        <label for="${id}_active">${display}</label>
        <input type="text" inputmode="decimal" name="loras[${name}][strength]" id="${id}_strength" value="1"
          class="kit-lora-cell-strength" aria-label="${display} strength"
          data-kit--lora-cell-target="value" data-action="input->kit--lora-cell#paint">
        <button type="button" class="kit-lora-cell-step" title="Strength − 0.05" aria-label="${display} strength minus"
          data-kit--lora-cell-target="step" data-kit--lora-cell-step-value="-0.05"
          data-action="click->kit--lora-cell#step">−</button>
        <span class="kit-meter-strip" aria-hidden="true">${segments}</span>
        <button type="button" class="kit-lora-cell-step" title="Strength + 0.05" aria-label="${display} strength plus"
          data-kit--lora-cell-target="step" data-kit--lora-cell-step-value="0.05"
          data-action="click->kit--lora-cell#step">+</button>
        <button type="button" class="kit-lora-cell-remove" title="Remove LoRA" aria-label="Remove ${display}"
          data-action="click->kit--lora-cell#remove">×</button>
      </div>`
  }

  displayFor(name) {
    const option = this.optionsValue.find((candidate) => candidate.name === name)

    return option ? option.display : name
  }
}

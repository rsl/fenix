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
    this.onCellRemoved = () => {
      this.syncTriggers()
      this.notifyChanged()
    }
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

    this.rowsTarget.appendChild(this.cellElement(name))
    this.syncTriggers()
    this.notifyChanged()
  }

  // The form's draft saver listens for change — programmatic add/remove
  // mutations must announce themselves like a real field edit.
  notifyChanged() {
    this.element.dispatchEvent(new Event("change", { bubbles: true }))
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

  // The cell LoraChipCell renders, built with DOM APIs so names and
  // display labels never land as markup: same classes, targets, actions,
  // and loras[NAME][…] field names. New rows start active at strength 1.
  cellElement(name) {
    const display = this.displayFor(name)
    const id = `lora_${name}`
    const cell = document.createElement("div")
    cell.className = "kit-lora-cell"
    cell.setAttribute("data-controller", "kit--lora-cell")
    cell.setAttribute("data-kit--lora-cell-name-value", name)

    const checkbox = this.inputElement("checkbox", `loras[${name}][active]`, `${id}_active`)
    checkbox.value = "true"
    checkbox.checked = true
    checkbox.className = "kit-lora-cell-active"
    checkbox.setAttribute("aria-label", `${display} active`)
    checkbox.setAttribute("data-kit--lora-cell-target", "active")
    checkbox.setAttribute("data-action", "change->kit--lora-cell#toggle")
    cell.appendChild(checkbox)

    const label = document.createElement("label")
    label.setAttribute("for", `${id}_active`)
    label.textContent = display
    cell.appendChild(label)

    const strength = this.inputElement("text", `loras[${name}][strength]`, `${id}_strength`)
    strength.setAttribute("inputmode", "decimal")
    strength.value = "1"
    strength.className = "kit-lora-cell-strength"
    strength.setAttribute("aria-label", `${display} strength`)
    strength.setAttribute("data-kit--lora-cell-target", "value")
    strength.setAttribute("data-action", "input->kit--lora-cell#paint")
    cell.appendChild(strength)

    cell.appendChild(this.stepButton("−", "-0.05", display, "minus"))
    cell.appendChild(this.meterStrip())
    cell.appendChild(this.stepButton("+", "0.05", display, "plus"))

    const remove = document.createElement("button")
    remove.type = "button"
    remove.className = "kit-lora-cell-remove"
    remove.title = "Remove LoRA"
    remove.setAttribute("aria-label", `Remove ${display}`)
    remove.setAttribute("data-action", "click->kit--lora-cell#remove")
    remove.textContent = "×"
    cell.appendChild(remove)
    return cell
  }

  inputElement(type, name, id) {
    const input = document.createElement("input")
    input.type = type
    input.name = name
    input.id = id
    return input
  }

  stepButton(sign, delta, display, label) {
    const button = document.createElement("button")
    button.type = "button"
    button.className = "kit-lora-cell-step"
    button.title = `Strength ${sign} 0.05`
    button.setAttribute("aria-label", `${display} strength ${label}`)
    button.setAttribute("data-kit--lora-cell-target", "step")
    button.setAttribute("data-kit--lora-cell-step-value", delta)
    button.setAttribute("data-action", "click->kit--lora-cell#step")
    button.textContent = sign
    return button
  }

  meterStrip() {
    const strip = document.createElement("span")
    strip.className = "kit-meter-strip"
    strip.setAttribute("aria-hidden", "true")
    for (let index = 0; index < 10; index += 1) {
      const segment = document.createElement("span")
      segment.className = "kit-meter-seg"
      segment.setAttribute("data-kit--lora-cell-target", "segment")
      segment.setAttribute("data-action", "click->kit--lora-cell#pick")
      strip.appendChild(segment)
    }
    return strip
  }

  displayFor(name) {
    const option = this.optionsValue.find((candidate) => candidate.name === name)

    return option ? option.display : name
  }
}

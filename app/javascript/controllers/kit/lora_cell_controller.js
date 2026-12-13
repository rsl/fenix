import { Controller } from "@hotwired/stimulus"

// One chip cell's behavior: the meter strip painted from the strength
// field, the active toggle's dim state, the ±0.05 steps with their
// clamp, segment picking, and the confirm-gated remove. The markup and
// field names are LoraChipCell's; nothing here invents styles — the
// is-off/is-armed/is-lit classes live in kit.css.
export default class extends Controller {
  static targets = ["active", "value", "step", "segment"]

  connect() {
    this.paint()
  }

  // The checkbox carries the row's on/off fact: flip the dim class to
  // match. The change event bubbles, so the list controller overhears
  // it for its trigger-chip sync.
  toggle() {
    this.element.classList.toggle("is-off", !this.activeTarget.checked)
  }

  // Repaint the strip from whatever the field holds — free typing, a
  // step, or a segment pick all land here.
  paint() {
    const lit = this.litSegments(this.strength())

    this.segmentTargets.forEach((segment, index) => {
      segment.classList.toggle("is-lit", index < lit)
    })
  }

  step(event) {
    const delta = parseFloat(event.currentTarget.getAttribute("data-kit--lora-cell-step-value"))

    this.setStrength(this.strength() + delta)
  }

  // Clicking a segment lights through it: the nth segment means n/10
  // of full strength.
  pick(event) {
    const index = this.segmentTargets.indexOf(event.currentTarget)

    if (index !== -1) this.setStrength((index + 1) / 10)
  }

  // Confirm-gated: the first click arms the button (is-armed, 2.5s
  // window); a second click inside the window removes the row and
  // announces it — the list controller syncs its trigger chips.
  remove(event) {
    const button = event.currentTarget

    if (!this.armed) {
      this.armed = true
      button.classList.add("is-armed")
      this.disarmTimer = setTimeout(() => {
        this.armed = false
        button.classList.remove("is-armed")
      }, 2500)
      return
    }

    clearTimeout(this.disarmTimer)
    this.element.remove()
    this.dispatch("removed")
  }

  strength() {
    const parsed = parseFloat(this.valueTarget.value)

    return Number.isFinite(parsed) ? parsed : 0
  }

  // Ten segments over 0..1 — the same mapping LoraChipCell paints
  // server-side, so a connect() repaint never flickers. Strength past
  // 1.0 reads as a full strip; the field itself clamps at 0..2.
  litSegments(strength) {
    return Math.min(10, Math.max(0, Math.round(strength * 10)))
  }

  setStrength(value) {
    const clamped = Math.min(2, Math.max(0, value))

    // The bare-number face: 1.0 renders "1", 0.85 stays "0.85" — the
    // same trim the server applies; rounding to 2 decimals keeps float
    // drift (0.85 − 0.05) out of the field.
    this.valueTarget.value = String(Math.round(clamped * 100) / 100)
    this.paint()
  }
}

import { Controller } from '@hotwired/stimulus'

// The toggle cell's live path: the title flips the stage's checkbox, and
// the cell dims whenever the box is unchecked — server-rendered state and
// client toggles land on the same class, so a reload repaint never shifts
// the cell's look.
export default class extends Controller {
  static targets = ['box']

  connect() {
    this.paint()
  }

  toggle() {
    this.boxTarget.checked = !this.boxTarget.checked
    this.paint()
    this.boxTarget.dispatchEvent(new Event('change', { bubbles: true }))
  }

  paint() {
    this.element.classList.toggle('is-off', !this.boxTarget.checked)
  }
}

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["value"]

  random() {
    this.setValue(this.randomSeed())
  }

  clear() {
    this.setValue("")
  }

  reuse() {
    const source = this.element.querySelector("[data-kit--seed-last-value]")
    if (source) this.setValue(source.getAttribute("data-kit--seed-last-value"))
  }

  // Fill the input and announce it — a programmatic value set fires no input
  // event on its own, so anything listening rides the dispatch.
  setValue(value) {
    this.valueTarget.value = value
    this.valueTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  // A uint64 from two crypto-random 32-bit halves, kept as a decimal string —
  // BigInt, because Number loses precision past 2^53.
  randomSeed() {
    const words = new Uint32Array(2)
    crypto.getRandomValues(words)
    return ((BigInt(words[0]) << 32n) | BigInt(words[1])).toString()
  }
}

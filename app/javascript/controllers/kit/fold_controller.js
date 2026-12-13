import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["trigger", "content"]

  connect() {
    this.restore()
  }

  toggle() {
    const open = this.contentTarget.hidden

    this.apply(open)
    this.persist(open)
  }

  // Apply the hidden/aria pair as one fact — the fold is open or closed.
  apply(open) {
    this.contentTarget.hidden = !open
    this.triggerTarget.setAttribute("aria-expanded", String(open))
  }

  // Collapse state lives in one cookie the server reads too, so folds render
  // in the visitor's state and a reload never flashes. The label is the key —
  // stable section names like "Idea" and "Dimensions" make readable entries.
  persist(open) {
    const folds = this.readFolds()

    folds[this.label] = open ? "open" : "closed"
    document.cookie = `kit_folds=${encodeURIComponent(JSON.stringify(folds))}; path=/; max-age=31536000; samesite=lax`
  }

  // Reconciliation for Turbo's cached snapshots: a cached page paints its
  // pre-toggle state for a frame; the cookie's entry wins where one exists.
  restore() {
    const stored = this.readFolds()[this.label]

    if (stored) this.apply(stored === "open")
  }

  // Anything malformed — missing entry, bad encoding, broken JSON — reads as
  // an empty map, which leaves every fold on its server-rendered state.
  readFolds() {
    const entry = document.cookie.split("; ").find((pair) => pair.startsWith("kit_folds="))
    if (!entry) return {}

    try {
      return JSON.parse(decodeURIComponent(entry.slice("kit_folds=".length)))
    } catch {
      return {}
    }
  }

  get label() {
    return this.triggerTarget.textContent
  }
}

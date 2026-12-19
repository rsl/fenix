import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { url: String }

  connect() {
    this.onEdit = () => this.queue()
    this.onLeave = () => this.discard()
    this.element.addEventListener("input", this.onEdit)
    this.element.addEventListener("change", this.onEdit)
    this.element.addEventListener("submit", this.onLeave)
    // visibilitychange fires both ways — only the hidden direction flushes.
    this.onHide = () => {
      if (document.hidden) this.flush()
    }
    window.addEventListener("pagehide", this.onHide)
    document.addEventListener("visibilitychange", this.onHide)
  }

  // Turbo teardown: no queued timer may fire a stale PATCH into a dead page,
  // and an in-flight one is aborted with the page.
  disconnect() {
    this.element.removeEventListener("input", this.onEdit)
    this.element.removeEventListener("change", this.onEdit)
    this.element.removeEventListener("submit", this.onLeave)
    window.removeEventListener("pagehide", this.onHide)
    document.removeEventListener("visibilitychange", this.onHide)
    clearTimeout(this.timer)
    this.abort?.abort()
  }

  // Edits queue a trailing save — 500ms of quiet coalesces rapid typing into
  // one PATCH. Change rides along after input; the timer just resets.
  queue() {
    this.pending = true
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.patch(), 500)
  }

  // The real POST persists everything — a queued draft would race it.
  discard() {
    this.pending = false
    clearTimeout(this.timer)
  }

  // The unload path: an edit followed quickly by a reload would die with the
  // page, so a queued save flushes immediately with keepalive to survive
  // unload. Guarded by pending — nothing queued is a no-op, and the rapid
  // double-fire (visibilitychange then pagehide) sends once.
  flush() {
    if (!this.pending) return

    this.pending = false
    clearTimeout(this.timer)
    this.patch(true)
  }

  // Silent by contract: the 204 has nothing to read, and a failed save must
  // never disturb the visitor (a 500 resolves unread; only the network
  // rejects, swallowed here). The next submit persists everything. The body
  // is the form's urlencoded fields — the authenticity token and every named
  // knob ride along. A newer patch aborts the one in flight so drafts never
  // land out of order.
  patch(keepalive = false) {
    this.pending = false
    this.abort?.abort()
    this.abort = new AbortController()

    fetch(this.urlValue, {
      method: "PATCH",
      body: new URLSearchParams(new FormData(this.element)),
      signal: this.abort.signal,
      keepalive,
    }).catch(() => {})
  }
}

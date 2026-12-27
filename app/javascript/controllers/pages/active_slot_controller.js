import { Controller } from '@hotwired/stimulus'
import { RunSubscription } from 'controllers/run_subscription'

// The active slot's live path: the relay broadcasts the in-flight run's
// preview frames as data URLs on the run's own stream, and this paints
// each frame onto the slot's media box — decoration only. The record
// still rules: a frame reload re-renders the slot from the run, wiping
// the painted frame until the next broadcast lands. Preview frames
// arrive throttled server-side, so no client coalescing is needed.
export default class extends Controller {
  static values = { runId: Number }

  connect() {
    this.runSubscription = new RunSubscription()
    this.runSubscription.subscribe('RunChannel', { run_id: this.runIdValue }, (payload) => this.paint(payload))
  }

  disconnect() {
    this.runSubscription.disconnect()
  }

  // Swap the hold box for the frame: one img per paint, replaced whole —
  // the previous frame's bytes die with its element. A payload without
  // preview pixels (a stage fact riding the same stream) is ignored.
  paint(payload) {
    if (!payload.preview) return
    if (this.paintingRunId && this.paintingRunId !== payload.run_id) return

    this.paintingRunId = payload.run_id
    const media = this.element.querySelector('[data-active-slot-media]')
    if (!media) return

    const frame = document.createElement('img')
    frame.className = 'kit-active-slot-image'
    frame.alt = ''
    frame.src = payload.preview
    media.replaceChildren(frame)
  }
}

import { Controller } from '@hotwired/stimulus'
import { createConsumer } from '@rails/actioncable'

// The run rail's live path: subscribe to the rail's signal stream and
// reload the frame on every fact. The frame's reload re-renders from the
// record server-side — the client keeps no state. Rapid facts coalesce
// into one reload; wake and focus reload too, so a sleeper tab self-heals.
// The controller lives on the region wrapper: is-refreshing shows the
// refreshing line and dims the stale pixels while a reload is in flight.
export default class extends Controller {
  static targets = ['frame']

  connect() {
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create(
      { channel: 'RunRailChannel' },
      { received: () => this.queueReload() },
    )
    this.reloadPending = null
    this.onVisibilityChange = () => { if (document.visibilityState === 'visible') this.queueReload() }
    this.onFocus = () => this.queueReload()
    this.onFrameLoad = () => this.clearRefreshing()
    this.onFrameError = () => this.clearRefreshing()
    document.addEventListener('visibilitychange', this.onVisibilityChange)
    window.addEventListener('focus', this.onFocus)
    this.element.addEventListener('turbo:frame-load', this.onFrameLoad)
    this.element.addEventListener('turbo:fetch-request-error', this.onFrameError)
  }

  disconnect() {
    document.removeEventListener('visibilitychange', this.onVisibilityChange)
    window.removeEventListener('focus', this.onFocus)
    this.element.removeEventListener('turbo:frame-load', this.onFrameLoad)
    this.element.removeEventListener('turbo:fetch-request-error', this.onFrameError)
    this.subscription?.unsubscribe()
    this.consumer?.disconnect()
    if (this.reloadPending) clearTimeout(this.reloadPending)
    this.clearRefreshing()
  }

  queueReload() {
    if (this.reloadPending) return
    this.reloadPending = setTimeout(() => {
      this.reloadPending = null
      this.reload()
    }, 250)
  }

  // Mark the region refreshing around the frame reload; the frame-load
  // listener and the finally both clear it, covering a reload that never
  // settles with a load event. The initial src load never passes here.
  async reload() {
    this.element.classList.add('is-refreshing')
    try {
      await this.frameTarget.reload()
    } finally {
      this.clearRefreshing()
    }
  }

  clearRefreshing() {
    this.element.classList.remove('is-refreshing')
  }
}

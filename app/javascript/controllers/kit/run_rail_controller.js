import { Controller } from '@hotwired/stimulus'
import { createConsumer } from '@rails/actioncable'

// The run rail's live path: subscribe to the rail's signal stream and
// reload the frame on every fact. The frame's reload re-renders from the
// record server-side — the client keeps no state. Rapid facts coalesce
// into one reload; wake and focus reload too, so a sleeper tab self-heals.
export default class extends Controller {
  connect() {
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create(
      { channel: 'RunRailChannel' },
      { received: () => this.queueReload() },
    )
    this.reloadPending = null
    this.onVisibilityChange = () => { if (document.visibilityState === 'visible') this.queueReload() }
    this.onFocus = () => this.queueReload()
    document.addEventListener('visibilitychange', this.onVisibilityChange)
    window.addEventListener('focus', this.onFocus)
  }

  disconnect() {
    document.removeEventListener('visibilitychange', this.onVisibilityChange)
    window.removeEventListener('focus', this.onFocus)
    this.subscription?.unsubscribe()
    this.consumer?.disconnect()
    if (this.reloadPending) clearTimeout(this.reloadPending)
  }

  queueReload() {
    if (this.reloadPending) return
    this.reloadPending = setTimeout(() => {
      this.reloadPending = null
      this.element.reload()
    }, 250)
  }
}

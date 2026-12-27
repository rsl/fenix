import { createConsumer } from '@rails/actioncable'

// One ActionCable consumer per controller, created lazily on the first
// subscription. Subscribing replaces the previous subscription; the
// consumer disconnects with the controller.
export class RunSubscription {
  subscribe(channel, params, received) {
    this.unsubscribe()
    this.consumer ||= createConsumer()
    this.subscription = this.consumer.subscriptions.create(
      { channel, ...params },
      { received: (payload) => received(payload) },
    )
  }

  unsubscribe() {
    this.subscription?.unsubscribe()
    this.subscription = null
  }

  disconnect() {
    this.unsubscribe()
    this.consumer?.disconnect()
    this.consumer = null
  }
}

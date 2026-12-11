import { createConsumer } from "@rails/actioncable"

let consumer

export function getCableConsumer() {
  if (!consumer) {
    consumer = createConsumer()
  }
  return consumer
}

export function resetCableConsumer() {
  if (consumer) {
    consumer.disconnect()
    consumer = null
  }
}
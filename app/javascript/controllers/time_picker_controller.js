import { Controller } from "@hotwired/stimulus"
import { formatTime, from12Hour, parseTime, to12Hour } from "es/date_utils"
import { announce } from "es/announce"
import { nextOverlayId } from "es/picker_common"
import { OverlayManager } from "es/overlay_manager"

export default class extends Controller {
  static targets = ["hidden", "trigger", "display", "clear", "backdrop", "panel", "columns"]

  static values = {
    step: { type: Number, default: 5 },
    hour12: { type: Boolean, default: false },
    min: String,
    max: String,
    clearable: { type: Boolean, default: true },
    placeholder: { type: String, default: "Select time" },
  }

  connect() {
    this.overlayId = nextOverlayId("time-picker")
    this._onTriggerPointerDown = (event) => {
      if (!this.panelTarget.hidden) event.stopPropagation()
    }
    this.triggerTarget.addEventListener("mousedown", this._onTriggerPointerDown)
    this.#syncFromHidden()
    this.lastCommitted = this.hiddenTarget.value.trim()
    this.#syncDisplay()
    this.#syncClearVisibility()
  }

  disconnect() {
    this.triggerTarget?.removeEventListener("mousedown", this._onTriggerPointerDown)
    this.#teardownOverlay()
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) this.open()
    else this.close()
  }

  onTriggerKeydown(event) {
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault()
      this.toggle(event)
    }
  }

  open() {
    this.#syncFromHidden()
    this.renderPanel()

    this.backdropTarget.hidden = false
    this.panelTarget.hidden = false
    this.triggerTarget.setAttribute("aria-expanded", "true")
    this.triggerTarget.classList.add("is-open")

    OverlayManager.push({
      id: this.overlayId,
      kind: "modal",
      el: this.panelTarget,
      dismissOnOutside: true,
      onEscape: (ev) => {
        ev.preventDefault()
        this.close()
      },
      release: () => this.#onOverlayRelease(),
    })

    this.panelTarget.querySelector("button[data-action*='stepHour'], button[data-action*='stepMinute']")?.focus()
  }

  close(event) {
    event?.preventDefault?.()
    if (this.panelTarget.hidden) return
    if (OverlayManager.has(this.overlayId)) {
      OverlayManager.pop(this.overlayId)
    } else {
      this.#onOverlayRelease()
    }
  }

  closeOnEscape(event) {
    if (event.key === "Escape" && !this.panelTarget.hidden) {
      event.stopPropagation()
      this.close()
    }
  }

  clear(event) {
    event?.preventDefault()
    event?.stopPropagation?.()
    this.#commitValue("")
    announce("Time cleared")
    this.close()
  }

  now(event) {
    event?.preventDefault()
    const now = new Date()
    const minutes = Math.floor(now.getMinutes() / this.stepValue) * this.stepValue
    this.#commit({ h: now.getHours(), m: minutes })
    this.renderPanel()
  }

  stepHour(event) {
    event.preventDefault()
    const delta = Number(event.currentTarget.dataset.delta)
    this.hours = (this.hours + delta + 24) % 24
    this.#commit({ h: this.hours, m: this.minutes })
    this.renderPanel()
  }

  stepMinute(event) {
    event.preventDefault()
    const delta = Number(event.currentTarget.dataset.delta)
    const span = Math.max(1, Math.floor(60 / this.stepValue))
    let index = Math.round(this.minutes / this.stepValue)
    index = (index + delta + span) % span
    this.minutes = index * this.stepValue
    this.#commit({ h: this.hours, m: this.minutes })
    this.renderPanel()
  }

  togglePeriod(event) {
    event.preventDefault()
    if (!this.hour12Value) return
    const nextPeriod = this.period === "AM" ? "PM" : "AM"
    const parts = from12Hour({
      h: this.displayHour ?? to12Hour({ h: this.hours, m: this.minutes }).h,
      m: this.minutes,
      period: nextPeriod,
    })
    this.period = nextPeriod
    this.#commit(parts)
    this.renderPanel()
  }

  renderPanel() {
    if (this.hour12Value) {
      const { h, period } = to12Hour({ h: this.hours, m: this.minutes })
      this.displayHour = h
      this.period = period
      this.columnsTarget.innerHTML = `${this.#spinColumn("Hour", h, "hour")}${this.#spinColumn("Minute", this.minutes, "minute")}
        <div class="es-timepicker__spin">
          <span class="es-timepicker__label">Period</span>
          <button type="button" class="es-timepicker__period" data-action="click->time-picker#togglePeriod" aria-label="Toggle AM PM">${period}</button>
        </div>`
    } else {
      this.columnsTarget.innerHTML = `${this.#spinColumn("Hours", this.hours, "hour")}${this.#spinColumn("Minutes", this.minutes, "minute")}`
    }
  }

  #spinColumn(label, value, kind) {
    const action = kind === "hour" ? "time-picker#stepHour" : "time-picker#stepMinute"
    const pad = String(value).padStart(2, "0")
    return `<div class="es-timepicker__spin">
      <span class="es-timepicker__label">${label}</span>
      <button type="button" class="es-timepicker__step" data-action="click->${action}" data-delta="1" aria-label="Increase ${label}">
        <span aria-hidden="true">▲</span>
      </button>
      <span class="es-timepicker__value" role="spinbutton" aria-valuenow="${value}" aria-label="${label}">${pad}</span>
      <button type="button" class="es-timepicker__step" data-action="click->${action}" data-delta="-1" aria-label="Decrease ${label}">
        <span aria-hidden="true">▼</span>
      </button>
    </div>`
  }

  #syncFromHidden() {
    const parsed = parseTime(this.hiddenTarget.value) || { h: 8, m: 0 }
    this.hours = parsed.h
    this.minutes = Math.round(parsed.m / this.stepValue) * this.stepValue
    if (this.minutes >= 60) {
      this.hours = (this.hours + 1) % 24
      this.minutes = 0
    }
  }

  #commit({ h, m }) {
    if (!this.#withinBounds({ h, m })) {
      announce("Time outside allowed range", { assertive: true })
      return
    }
    this.hours = h
    this.minutes = m
    this.#commitValue(formatTime({ h, m }))
  }

  #commitValue(value) {
    this.hiddenTarget.value = value
    this.lastCommitted = value
    this.#syncDisplay()
    this.#syncClearVisibility()
    this.hiddenTarget.dispatchEvent(new Event("input", { bubbles: true }))
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
    if (value) announce(`Time ${this.#formatDisplay(value)}`)
  }

  #syncDisplay() {
    const value = this.hiddenTarget.value.trim()
    this.displayTarget.textContent = value ? this.#formatDisplay(value) : this.placeholderValue
    this.triggerTarget.classList.toggle("is-empty", !value)
  }

  #formatDisplay(value) {
    const parsed = parseTime(value)
    if (!parsed) return value
    if (!this.hour12Value) return formatTime(parsed)
    const { h, m, period } = to12Hour(parsed)
    return `${h}:${String(m).padStart(2, "0")} ${period}`
  }

  #syncClearVisibility() {
    if (!this.hasClearTarget) return
    const show = this.clearableValue && this.hiddenTarget.value.trim() !== "" && !this.triggerTarget.disabled
    this.clearTarget.hidden = !show
    this.clearTarget.classList.toggle("is-hidden", !show)
  }

  #withinBounds({ h, m }) {
    const current = formatTime({ h, m })
    if (this.hasMinValue && this.minValue && current < this.minValue) return false
    if (this.hasMaxValue && this.maxValue && current > this.maxValue) return false
    return true
  }

  #onOverlayRelease() {
    this.backdropTarget.hidden = true
    this.panelTarget.hidden = true
    this.triggerTarget.setAttribute("aria-expanded", "false")
    this.triggerTarget.classList.remove("is-open")
    this.triggerTarget.focus({ preventScroll: true })
  }

  #teardownOverlay() {
    if (OverlayManager.has(this.overlayId)) OverlayManager.pop(this.overlayId)
    else if (this.hasPanelTarget && !this.panelTarget.hidden) this.#onOverlayRelease()
  }
}

import { Controller } from "@hotwired/stimulus"
import { formatTime, from12Hour, parseTime, to12Hour } from "es/date_utils"
import { announce } from "es/announce"
import {
  closeNonmodalOverlay,
  openNonmodalOverlay,
  PanelFocusTrap,
  nextOverlayId,
} from "es/picker_common"

export default class extends Controller {
  static targets = ["input", "trigger", "panel", "columns"]

  static values = {
    step: { type: Number, default: 5 },
    hour12: { type: Boolean, default: false },
    min: String,
    max: String,
    clearable: { type: Boolean, default: true },
  }

  connect() {
    this.overlayId = nextOverlayId("time-picker")
    this.focusTrap = new PanelFocusTrap()
    this.#syncFromInput()
  }

  disconnect() {
    closeNonmodalOverlay(this.overlayId)
    this.focusTrap.deactivate()
  }

  toggle(event) {
    event?.preventDefault()
    if (this.panelTarget.hidden) this.open()
    else this.close()
  }

  open() {
    this.#syncFromInput()
    this.renderPanel()
    openNonmodalOverlay({
      panel: this.panelTarget,
      trigger: this.triggerTarget,
      overlayId: this.overlayId,
      onRelease: () => this.focusTrap.deactivate(),
    })
    this.focusTrap.activate(this.panelTarget, { onEscape: () => this.close() })
  }

  close() {
    closeNonmodalOverlay(this.overlayId)
  }

  clear(event) {
    event?.preventDefault()
    this.inputTarget.value = ""
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    announce("Time cleared")
  }

  onInputBlur() {
    const raw = this.inputTarget.value.trim()
    if (raw === "") return
    const parsed = this.#parseDisplay(raw)
    if (!parsed) {
      announce("Invalid time", { assertive: true })
      return
    }
    this.#commit(parsed)
  }

  now(event) {
    event.preventDefault()
    const now = new Date()
    this.#commit({ h: now.getHours(), m: Math.floor(now.getMinutes() / this.stepValue) * this.stepValue })
    this.close()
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
    this.minutes = (this.minutes + delta * this.stepValue + 60) % 60
    this.#commit({ h: this.hours, m: this.minutes })
    this.renderPanel()
  }

  togglePeriod(event) {
    event.preventDefault()
    if (!this.hour12Value) return
    const nextPeriod = this.period === "AM" ? "PM" : "AM"
    const parts = from12Hour({ h: this.displayHour ?? to12Hour({ h: this.hours, m: this.minutes }).h, m: this.minutes, period: nextPeriod })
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
          <span class="es-field-hint es-timepicker__label">Period</span>
          <button type="button" class="es-btn es-btn--ghost es-btn--sm es-timepicker__value" data-action="click->time-picker#togglePeriod" aria-label="Toggle AM PM">${period}</button>
        </div>`
    } else {
      this.columnsTarget.innerHTML = `${this.#spinColumn("Hours", this.hours, "hour")}${this.#spinColumn("Minutes", this.minutes, "minute")}`
    }
  }

  #spinColumn(label, value, kind) {
    const action = kind === "hour" ? "time-picker#stepHour" : "time-picker#stepMinute"
    const pad = String(value).padStart(2, "0")
    return `<div class="es-timepicker__spin">
      <span class="es-field-hint es-timepicker__label">${label}</span>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->${action}" data-delta="1" aria-label="Increase ${label}">▲</button>
      <span class="es-timepicker__value" role="spinbutton" aria-valuenow="${value}">${pad}</span>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->${action}" data-delta="-1" aria-label="Decrease ${label}">▼</button>
    </div>`
  }

  #syncFromInput() {
    const parsed = this.#parseDisplay(this.inputTarget.value) || { h: 0, m: 0 }
    this.hours = parsed.h
    this.minutes = parsed.m
  }

  #parseDisplay(raw) {
    const trimmed = String(raw).trim()
    if (!trimmed) return null
    const parts = trimmed.match(/^(\d{1,2}):(\d{2})\s*(AM|PM)?$/i)
    if (parts && this.hour12Value) {
      const period = (parts[3] || "AM").toUpperCase()
      return from12Hour({ h: Number(parts[1]), m: Number(parts[2]), period })
    }
    return parseTime(trimmed)
  }

  #commit({ h, m }) {
    if (!this.#withinBounds({ h, m })) {
      announce("Time outside allowed range", { assertive: true })
      return
    }
    this.hours = h
    this.minutes = m
    if (this.hour12Value) {
      const { h: dh, m: dm, period } = to12Hour({ h, m })
      this.inputTarget.value = `${dh}:${String(dm).padStart(2, "0")} ${period}`
    } else {
      this.inputTarget.value = formatTime({ h, m })
    }
    this.inputTarget.dispatchEvent(new Event("change", { bubbles: true }))
    announce(`Time ${this.inputTarget.value}`)
  }

  #withinBounds({ h, m }) {
    const current = formatTime({ h, m })
    if (this.hasMinValue && this.minValue && current < this.minValue) return false
    if (this.hasMaxValue && this.maxValue && current > this.maxValue) return false
    return true
  }
}
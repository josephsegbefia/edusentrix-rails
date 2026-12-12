import { Controller } from "@hotwired/stimulus"
import {
  addMonths,
  buildMonthGrid,
  formatISODate,
  formatTime,
  isDateDisabled,
  parseISODate,
  parseTime,
  todayLocal,
  to12Hour,
  zonedDateTimeToUtcIso,
} from "es/date_utils"
import { announce } from "es/announce"
import {
  closeNonmodalOverlay,
  formatMonthYear,
  openNonmodalOverlay,
  PanelFocusTrap,
  weekdayLabels,
  nextOverlayId,
} from "es/picker_common"

export default class extends Controller {
  static targets = [
    "dateInput",
    "timeInput",
    "timeDisplay",
    "isoInput",
    "dateTrigger",
    "timeTrigger",
    "datePanel",
    "dateCalendar",
    "timePanel",
    "timeBackdrop",
    "timeColumns",
  ]

  static values = {
    weekStartsOn: { type: Number, default: 1 },
    step: { type: Number, default: 5 },
    hour12: { type: Boolean, default: false },
    submitIso: { type: Boolean, default: false },
    timeZone: String,
    locale: String,
    clearable: { type: Boolean, default: true },
  }

  connect() {
    this.dateOverlayId = nextOverlayId("dt-date")
    this.timeOverlayId = nextOverlayId("dt-time")
    this.focusTrap = new PanelFocusTrap()
    const parsed = parseISODate(this.dateInputTarget.value) || todayLocal()
    this.viewYear = parsed.y
    this.viewMonth = parsed.m
    const time = parseTime(this.timeInputTarget.value) || { h: 0, m: 0 }
    this.hours = time.h
    this.minutes = time.m
    this.#syncTimeDisplay()
    this.sync()
  }

  disconnect() {
    closeNonmodalOverlay(this.dateOverlayId)
    closeNonmodalOverlay(this.timeOverlayId)
    this.focusTrap.deactivate()
  }

  clear(event) {
    event?.preventDefault()
    this.dateInputTarget.value = ""
    this.timeInputTarget.value = ""
    if (this.hasIsoInputTarget) this.isoInputTarget.value = ""
    this.#syncTimeDisplay()
    this.sync()
    announce("Date and time cleared")
  }

  sync() {
    if (!this.submitIsoValue || !this.hasIsoInputTarget) return
    const date = parseISODate(this.dateInputTarget.value)
    const time = parseTime(this.timeInputTarget.value) || parseTime(this.#displayTime({ h: this.hours, m: this.minutes }))
    if (!date || !time) {
      this.isoInputTarget.value = ""
      return
    }
    if (!this.hasTimeZoneValue || !this.timeZoneValue) {
      this.isoInputTarget.value = ""
      return
    }
    this.isoInputTarget.value = zonedDateTimeToUtcIso(date, time, this.timeZoneValue)
  }

  toggleDate(event) {
    event.preventDefault()
    if (this.datePanelTarget.hidden) this.#openDate()
    else closeNonmodalOverlay(this.dateOverlayId)
  }

  toggleTime(event) {
    event.preventDefault()
    if (this.timePanelTarget.hidden) this.#openTime()
    else this.closeTime()
  }

  closeTime(event) {
    event?.preventDefault?.()
    if (this.hasTimeBackdropTarget) this.timeBackdropTarget.hidden = true
    this.timePanelTarget.hidden = true
    this.timeTriggerTarget.setAttribute("aria-expanded", "false")
    this.timeTriggerTarget.classList.remove("is-open")
    closeNonmodalOverlay(this.timeOverlayId)
    this.focusTrap.deactivate()
  }

  #openDate() {
    openNonmodalOverlay({
      panel: this.datePanelTarget,
      trigger: this.dateTriggerTarget,
      overlayId: this.dateOverlayId,
      onRelease: () => this.focusTrap.deactivate(),
    })
    this.focusTrap.activate(this.datePanelTarget, { onEscape: () => closeNonmodalOverlay(this.dateOverlayId) })
    this.#renderDateCalendar()
  }

  #openTime() {
    this.#renderTimePanel()
    if (this.hasTimeBackdropTarget) this.timeBackdropTarget.hidden = false
    this.timePanelTarget.hidden = false
    this.timeTriggerTarget.setAttribute("aria-expanded", "true")
    this.timeTriggerTarget.classList.add("is-open")
    openNonmodalOverlay({
      panel: this.timePanelTarget,
      trigger: this.timeTriggerTarget,
      overlayId: this.timeOverlayId,
      onRelease: () => {
        if (this.hasTimeBackdropTarget) this.timeBackdropTarget.hidden = true
        this.timePanelTarget.hidden = true
        this.timeTriggerTarget.setAttribute("aria-expanded", "false")
        this.timeTriggerTarget.classList.remove("is-open")
        this.focusTrap.deactivate()
      },
    })
    this.focusTrap.activate(this.timePanelTarget, { onEscape: () => this.closeTime() })
  }

  prevMonth(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, -1)
    this.viewYear = next.y
    this.viewMonth = next.m
    this.#renderDateCalendar()
  }

  nextMonth(event) {
    event.preventDefault()
    const next = addMonths({ y: this.viewYear, m: this.viewMonth, d: 1 }, 1)
    this.viewYear = next.y
    this.viewMonth = next.m
    this.#renderDateCalendar()
  }

  selectDay(event) {
    event.preventDefault()
    const iso = event.currentTarget.dataset.date
    const date = parseISODate(iso)
    if (!date || isDateDisabled(date, {})) return
    this.dateInputTarget.value = iso
    this.sync()
    announce(`Date ${iso}`)
    closeNonmodalOverlay(this.dateOverlayId)
  }

  stepHour(event) {
    event.preventDefault()
    const delta = Number(event.currentTarget.dataset.delta)
    this.hours = (this.hours + delta + 24) % 24
    this.#commitTime()
    this.#renderTimePanel()
  }

  stepMinute(event) {
    event.preventDefault()
    const delta = Number(event.currentTarget.dataset.delta)
    this.minutes = (this.minutes + delta * this.stepValue + 60) % 60
    this.#commitTime()
    this.#renderTimePanel()
  }

  #commitTime() {
    this.timeInputTarget.value = formatTime({ h: this.hours, m: this.minutes })
    this.#syncTimeDisplay()
    this.sync()
    announce(`Time ${this.#displayTime({ h: this.hours, m: this.minutes })}`)
  }

  #syncTimeDisplay() {
    if (!this.hasTimeDisplayTarget) return
    const value = this.timeInputTarget.value.trim()
    this.timeDisplayTarget.textContent = value
      ? this.#displayTime(parseTime(value) || { h: this.hours, m: this.minutes })
      : "Select time"
    this.timeTriggerTarget.classList.toggle("is-empty", !value)
  }

  #displayTime({ h, m }) {
    if (this.hour12Value) {
      const { h: dh, m: dm, period } = to12Hour({ h, m })
      return `${dh}:${String(dm).padStart(2, "0")} ${period}`
    }
    return formatTime({ h, m })
  }

  #renderDateCalendar() {
    const locale = this.hasLocaleValue ? this.localeValue : undefined
    const grid = buildMonthGrid(this.viewYear, this.viewMonth, this.weekStartsOnValue)
    const selected = parseISODate(this.dateInputTarget.value)
    const header = `<div class="es-calendar__header">
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-time-picker#prevMonth">&lsaquo;</button>
      <div class="es-calendar__title">${formatMonthYear(this.viewYear, this.viewMonth, locale)}</div>
      <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->date-time-picker#nextMonth">&rsaquo;</button>
    </div>`
    const weekdays = `<div class="es-calendar__weekdays">${weekdayLabels(this.weekStartsOnValue, locale)
      .map((w) => `<div class="es-calendar__weekday">${w}</div>`)
      .join("")}</div>`
    const days = grid
      .map((date) => {
        const iso = formatISODate(date)
        const outside = date.m !== this.viewMonth
        const isSelected = selected && iso === formatISODate(selected)
        const cls = ["es-calendar__day", outside && "is-outside", isSelected && "is-selected"].filter(Boolean).join(" ")
        return `<button type="button" class="${cls}" data-date="${iso}" data-action="click->date-time-picker#selectDay" aria-selected="${isSelected ? "true" : "false"}">${date.d}</button>`
      })
      .join("")
    this.dateCalendarTarget.innerHTML = `${header}${weekdays}<div class="es-calendar__grid">${days}</div>`
  }

  #renderTimePanel() {
    const spin = (label, value, kind) => {
      const action = kind === "hour" ? "date-time-picker#stepHour" : "date-time-picker#stepMinute"
      return `<div class="es-timepicker__spin">
        <span class="es-timepicker__label">${label}</span>
        <button type="button" class="es-timepicker__step" data-action="click->${action}" data-delta="1" aria-label="Increase ${label}"><span aria-hidden="true">▲</span></button>
        <span class="es-timepicker__value" role="spinbutton" aria-valuenow="${value}">${String(value).padStart(2, "0")}</span>
        <button type="button" class="es-timepicker__step" data-action="click->${action}" data-delta="-1" aria-label="Decrease ${label}"><span aria-hidden="true">▼</span></button>
      </div>`
    }
    const hourDisplay = this.hour12Value ? to12Hour({ h: this.hours, m: this.minutes }).h : this.hours
    this.timeColumnsTarget.innerHTML = `${spin("Hour", hourDisplay, "hour")}${spin("Minute", this.minutes, "minute")}`
  }
}
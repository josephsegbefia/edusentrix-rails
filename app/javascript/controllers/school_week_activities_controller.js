import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["list", "template", "breakTemplate"]

  add() {
    if (this.hasTemplateTarget) {
      const node = this.templateTarget.content.cloneNode(true)
      this.listTarget.appendChild(node)
      return
    }

    const row = document.createElement("div")
    row.className = "es-activity-editor__row es-form-grid"
    row.innerHTML = `
      <label class="es-field"><span class="es-field__label">Name</span><input type="text" name="items[][label]" class="es-input" /></label>
      <input type="hidden" name="items[][classification]" value="custom" />
      ${this.#timeField("items[][starts_at]", "Starts")}
      ${this.#timeField("items[][ends_at]", "Ends")}
      <label class="es-field"><span class="es-field__label">Minutes</span><input type="number" name="items[][duration_minutes]" class="es-input" min="5" /></label>
    `
    this.listTarget.appendChild(row)
  }

  addBreak() {
    if (this.hasBreakTemplateTarget) {
      const node = this.breakTemplateTarget.content.cloneNode(true)
      this.listTarget.appendChild(node)
      return
    }

    const fieldset = document.createElement("fieldset")
    fieldset.className = "es-fieldset es-break-editor"
    fieldset.innerHTML = `
      <legend>Break or meal</legend>
      <div class="es-form-grid">
        <label class="es-field"><span class="es-field__label">Name</span><input type="text" name="items[][label]" class="es-input" value="Break" /></label>
        <label class="es-field"><span class="es-field__label">Type</span>
          <select name="items[][classification]" class="es-input"><option value="break">Break</option><option value="meal">Meal</option></select>
        </label>
        <label class="es-field"><span class="es-field__label">When</span>
          <select name="items[][placement]" class="es-input"><option value="fixed">At a specific time</option><option value="after_period">After a period</option></select>
        </label>
        ${this.#timeField("items[][starts_at]", "Starts")}
        ${this.#timeField("items[][ends_at]", "Ends")}
        <label class="es-field"><span class="es-field__label">Minutes</span><input type="number" name="items[][duration_minutes]" class="es-input" min="5" /></label>
        <label class="es-field"><span class="es-field__label">After period</span><input type="number" name="items[][after_period]" class="es-input" min="1" /></label>
      </div>
    `
    this.listTarget.appendChild(fieldset)
  }

  #timeField(name, label) {
    const id = `sw-time-${Math.random().toString(36).slice(2, 9)}`
    return `
      <div class="es-field">
        <label class="es-label" for="${id}">${label}</label>
        <div class="es-timepicker"
             data-controller="time-picker"
             data-time-picker-step-value="5"
             data-time-picker-hour12-value="false"
             data-time-picker-clearable-value="true"
             data-time-picker-placeholder-value="Select time"
             data-action="keydown@window->time-picker#closeOnEscape">
          <input type="hidden" name="${name}" id="${id}" value="" data-time-picker-target="hidden" />
          <div class="es-timepicker__input-row">
            <button type="button" class="es-timepicker__trigger is-empty" id="${id}_trigger"
                    aria-haspopup="dialog" aria-expanded="false" aria-label="${label}"
                    data-time-picker-target="trigger"
                    data-action="click->time-picker#toggle keydown->time-picker#onTriggerKeydown">
              <span class="es-timepicker__trigger-icon" aria-hidden="true">
                <svg class="es-icon" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/></svg>
              </span>
              <span class="es-timepicker__display" data-time-picker-target="display">Select time</span>
            </button>
            <button type="button" class="es-timepicker__clear is-hidden" aria-label="Clear time" hidden
                    data-time-picker-target="clear" data-action="click->time-picker#clear">
              <svg class="es-icon" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>
            </button>
          </div>
          <div class="es-timepicker__backdrop" hidden data-time-picker-target="backdrop" data-action="click->time-picker#close"></div>
          <div class="es-timepicker__panel es-timepicker__panel--modal" hidden role="dialog" aria-modal="true" aria-label="Choose time" data-time-picker-target="panel">
            <div class="es-timepicker__panel-header"><p class="es-timepicker__panel-title">Choose a time</p></div>
            <div class="es-timepicker__columns" data-time-picker-target="columns"></div>
            <div class="es-timepicker__footer">
              <button type="button" class="es-btn es-btn--ghost es-btn--sm" data-action="click->time-picker#now">Now</button>
              <button type="button" class="es-btn es-btn--primary es-btn--sm" data-action="click->time-picker#close">Done</button>
            </div>
          </div>
        </div>
      </div>
    `
  }
}

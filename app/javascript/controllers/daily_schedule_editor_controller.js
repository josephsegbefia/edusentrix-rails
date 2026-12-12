import { Controller } from "@hotwired/stimulus"

// Visual daily schedule editor: debounced preview, undo/redo, activity compose.
export default class extends Controller {
  static targets = [
    "preview",
    "form",
    "save",
    "settings",
    "hint",
    "activitiesJson",
    "undoBtn",
    "redoBtn",
    "activityLabel",
    "afterPeriod",
    "activityDuration",
    "relativeFields",
    "fixedFields",
    "structuredFields",
    "activityDialog",
    "activityPicker",
    "activityDetails",
    "activityEditId",
    "activitySubmit",
    "activityEffect",
    "activityAlert",
    "activityLabelHint",
    "fixedDuration",
    "activityEndsAt",
    "fixedEndsHint",
    "addActivityBtn",
    "dirtyStatus",
    "helpSheet"
  ]

  static values = {
    previewUrl: String,
    mode: { type: String, default: "edit" },
    sequence: { type: Number, default: 0 },
    hintKey: { type: String, default: "es-daily-editor-hint-v2-dismissed" }
  }

  connect() {
    this._timer = null
    this._history = []
    this._future = []
    this._historyLimit = 30
    this._restoring = false
    this._previewEpoch = 0
    this._dirty = false
    this._labelTouched = false
    this.element.addEventListener("selection-group:changed", this.onPlacementChange)
    if (this.hasHintTarget && window.localStorage?.getItem(this.hintKeyValue) === "1") {
      this.hintTarget.hidden = true
    }
    this.pushHistory()
    this.syncStructuredVisibility()
    this.syncPlacementFields()
    this.syncDayEnvelope()
    this.syncSaveButton()
    this.refreshPeriodOptions()
    this.syncActivityForm()
    this.syncDirtyStatus()
  }

  disconnect() {
    if (this._timer) window.clearTimeout(this._timer)
    this.element.removeEventListener("selection-group:changed", this.onPlacementChange)
  }

  onFormChange = (event) => {
    if (this.isTransientEditorInteraction(event)) return
    this.syncStructuredVisibility()
    if (!this._restoring) {
      this._dirty = true
      this.pushHistory()
      this.queuePreview()
      this.syncDirtyStatus()
    }
  }

  onPlacementChange = (event) => {
    const name = event?.detail?.name || event?.target?.name
    if (name === "activity_type" || name === "activity_placement") {
      this.onActivityPickerChange()
      return
    }
    if (this.isTransientEditorInteraction(event)) return
    this.syncPlacementFields()
    this.syncStructuredVisibility()
    if (!this._restoring) {
      this._dirty = true
      this.pushHistory()
      this.queuePreview()
      this.syncDirtyStatus()
    }
  }

  // Activity-picker fields live inside the editor form; their events must not
  // queue live preview or mark the draft dirty until committed.
  isTransientEditorInteraction(event) {
    const target = event?.target
    if (!target) return false
    if (target.closest?.(".es-activity-picker")) return true
    const name = target.name || ""
    if (name.startsWith("activity_")) return true
    return false
  }

  onActivityPickerChange = () => {
    const type = this.selectedActivityType()
    if (type && this.hasActivityDetailsTarget) this.activityDetailsTarget.hidden = false
    if (type && !this._labelTouched && this.hasActivityLabelTarget) {
      this.activityLabelTarget.value = this.defaultLabel(type)
      this.activityLabelTarget.placeholder = this.defaultLabel(type)
    }
    if (this.hasActivityLabelHintTarget) {
      this.activityLabelHintTarget.textContent = type === "custom"
        ? "Custom activities need a name."
        : "Suggested names update with the activity type."
    }
    this.syncPlacementFields()
    this.syncFixedEnds()
    this.syncActivityEffect()
    this.syncActivityForm()
  }

  syncPlacementFields() {
    const placement = this.element.querySelector('input[name="activity_placement"]:checked')?.value || "relative"
    if (this.hasRelativeFieldsTarget) this.relativeFieldsTarget.hidden = placement !== "relative"
    if (this.hasFixedFieldsTarget) this.fixedFieldsTarget.hidden = placement !== "fixed"
  }

  syncStructuredVisibility() {
    const approach = this.element.querySelector('input[name="schedule[approach]"]:checked')?.value
      || this.element.querySelector('input[name="schedule[approach]"][type="hidden"]')?.value
      || "structured"
    if (this.hasStructuredFieldsTarget) {
      this.structuredFieldsTarget.hidden = approach === "flexible"
    }
  }

  openSettings(event) {
    event?.preventDefault()
    if (!this.hasSettingsTarget) return
    this.settingsTarget.hidden = false
    this.settingsTarget.scrollIntoView({ block: "nearest", behavior: "instant" })
    this.settingsTarget.querySelector("input:not([type='hidden'])")?.focus({ preventScroll: true })
  }

  dismissHint() {
    if (this.hasHintTarget) this.hintTarget.hidden = true
    try { window.localStorage?.setItem(this.hintKeyValue, "1") } catch (_) { /* ignore */ }
  }

  openHelp(event) {
    event?.preventDefault()
    if (this.hasHelpSheetTarget) {
      this.helpSheetTarget.hidden = false
      this.helpSheetTarget.querySelector("button, [href], input")?.focus?.({ preventScroll: true })
    }
  }

  closeHelp(event) {
    event?.preventDefault()
    if (this.hasHelpSheetTarget) this.helpSheetTarget.hidden = true
  }

  toggleAllLevels(event) {
    const on = event.currentTarget.checked
    const levels = this.modeValue === "create" && this.element.querySelector('select[name="schedule[education_level_ids][]"]')
    if (levels) {
      if (on) Array.from(levels.options).forEach(option => { option.selected = false })
      levels.dispatchEvent(new Event("change", { bubbles: true }))
      return
    }
    this.element.querySelectorAll('input[name="schedule[education_level_ids][]"]').forEach((input) => {
      input.checked = on
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
  }

  selectWeekdays(event) {
    event.preventDefault()
    const days = (event.currentTarget.dataset.days || "").split(",").map((d) => d.trim())
    this.element.querySelectorAll('input[name="schedule[weekdays][]"]').forEach((input) => {
      input.checked = days.includes(String(input.value))
      input.dispatchEvent(new Event("change", { bubbles: true }))
    })
  }

  openActivityDialog(event) {
    event?.preventDefault?.()
    this.resetActivityForm({ preselect: null })
    this.openActivityDialogHost()
  }

  addBreak(event) {
    event.preventDefault()
    this.resetActivityForm({ preselect: "break", reveal: true })
    this.openActivityDialogHost()
  }

  editActivity(event) {
    event.preventDefault()
    const id = event.currentTarget?.dataset?.activityId
    const activity = this.readActivities().find((row) => String(row.id) === String(id))
    if (!activity) return
    this.populateActivityForm(activity)
    this.openActivityDialogHost()
  }

  removeActivity(event) {
    event.preventDefault()
    const id = event.currentTarget?.dataset?.activityId
    if (!id) return
    this.mutateDocument(() => {
      this.writeActivities(this.readActivities().filter((row) => String(row.id) !== String(id)))
    })
  }

  openActivityDialogHost() {
    window.dispatchEvent(new CustomEvent("dialog:open", {
      detail: { id: "activity-picker-dialog" }
    }))
  }

  resetActivityForm({ preselect = null, reveal = false } = {}) {
    this._labelTouched = false
    if (this.hasActivityEditIdTarget) this.activityEditIdTarget.value = ""
    this.setActivityType(preselect)
    this.setActivityPlacement("relative")
    if (this.hasActivityLabelTarget) {
      this.activityLabelTarget.value = preselect ? this.defaultLabel(preselect) : ""
      this.activityLabelTarget.placeholder = preselect ? this.defaultLabel(preselect) : "Optional — we suggest a name"
    }
    if (this.hasAfterPeriodTarget) {
      const options = Array.from(this.afterPeriodTarget.options)
      const preferred = options.find((opt) => opt.value === "2") || options[0]
      if (preferred) this.afterPeriodTarget.value = preferred.value
    }
    if (this.hasActivityDurationTarget) this.activityDurationTarget.value = "15"
    if (this.hasFixedDurationTarget) this.fixedDurationTarget.value = "20"
    const starts = this.element.querySelector('[name="activity_starts_at"]')
    if (starts) starts.value = "10:00"
    this.syncFixedEnds()
    if (this.hasActivityDetailsTarget) this.activityDetailsTarget.hidden = !(reveal || preselect)
    if (this.hasActivitySubmitTarget) {
      this.activitySubmitTarget.textContent = "Add to schedule"
    }
    const title = document.querySelector("#activity-picker-dialog-title")
    if (title) title.textContent = "Add activity"
    this.clearActivityAlert()
    this.syncPlacementFields()
    this.syncActivityEffect()
    this.syncActivityForm()
  }

  populateActivityForm(activity) {
    this._labelTouched = true
    if (this.hasActivityEditIdTarget) this.activityEditIdTarget.value = activity.id || ""
    const type = this.typeFromActivity(activity)
    this.setActivityType(type)
    if (this.hasActivityLabelTarget) this.activityLabelTarget.value = activity.label || this.defaultLabel(type)
    const relative = activity.placement_rule === "relative_after_period"
    this.setActivityPlacement(relative ? "relative" : "fixed")
    if (relative) {
      if (this.hasAfterPeriodTarget) this.afterPeriodTarget.value = String(activity.after_period || 2)
      if (this.hasActivityDurationTarget) this.activityDurationTarget.value = String(activity.duration_minutes || 15)
    } else {
      const starts = this.element.querySelector('[name="activity_starts_at"]')
      if (starts) starts.value = activity.starts_at || "10:00"
      const duration = this.minutesBetween(activity.starts_at, activity.ends_at) || activity.duration_minutes || 20
      if (this.hasFixedDurationTarget) this.fixedDurationTarget.value = String(duration)
      this.syncFixedEnds()
    }
    if (this.hasActivityDetailsTarget) this.activityDetailsTarget.hidden = false
    if (this.hasActivitySubmitTarget) this.activitySubmitTarget.textContent = "Save changes"
    const title = document.querySelector("#activity-picker-dialog-title")
    if (title) title.textContent = "Edit activity"
    this.clearActivityAlert()
    this.syncPlacementFields()
    this.syncActivityEffect()
    this.syncActivityForm()
  }

  setActivityType(value) {
    this.element.querySelectorAll('input[name="activity_type"]').forEach((input) => {
      input.checked = value != null && input.value === value
      input.closest(".es-selection-card")?.classList.toggle("is-selected", input.checked)
    })
  }

  setActivityPlacement(value) {
    this.element.querySelectorAll('input[name="activity_placement"]').forEach((input) => {
      input.checked = input.value === value
      input.closest(".es-selection-card")?.classList.toggle("is-selected", input.checked)
    })
  }

  selectedActivityType() {
    return this.element.querySelector('input[name="activity_type"]:checked')?.value || null
  }

  typeFromActivity(activity) {
    const label = (activity.label || "").toLowerCase()
    if (activity.classification === "custom") {
      if (label.includes("worship")) return "worship"
      if (label.includes("sport") || label.includes("pe")) return "sports"
      if (label.includes("read")) return "reading"
      return "custom"
    }
    return activity.classification || "custom"
  }

  syncFixedEnds() {
    const starts = this.element.querySelector('[name="activity_starts_at"]')?.value || "10:00"
    const duration = Number(this.hasFixedDurationTarget ? this.fixedDurationTarget.value : 20) || 20
    const ends = this.addMinutes(starts, duration)
    if (this.hasActivityEndsAtTarget) this.activityEndsAtTarget.value = ends
    if (this.hasFixedEndsHintTarget) this.fixedEndsHintTarget.textContent = `Ends at ${ends}`
  }

  syncActivityEffect() {
    if (!this.hasActivityEffectTarget) return
    const type = this.selectedActivityType()
    if (!type) {
      this.activityEffectTarget.textContent = "Choose an activity type to continue."
      return
    }
    const label = (this.hasActivityLabelTarget && this.activityLabelTarget.value.trim()) || this.defaultLabel(type)
    const placement = this.element.querySelector('input[name="activity_placement"]:checked')?.value || "relative"
    if (placement === "relative") {
      const period = this.hasAfterPeriodTarget ? this.afterPeriodTarget.value : "2"
      const duration = Number(this.hasActivityDurationTarget ? this.activityDurationTarget.value : 15) || 15
      const option = this.hasAfterPeriodTarget
        ? this.afterPeriodTarget.selectedOptions?.[0]?.textContent
        : `Period ${period}`
      const range = this.estimateRelativeRange(Number(period), duration)
      this.activityEffectTarget.textContent = range
        ? `${label} will run from ${range.starts} to ${range.ends} after ${option}.`
        : `${label} · ${duration} min after ${option}.`
    } else {
      this.syncFixedEnds()
      const starts = this.element.querySelector('[name="activity_starts_at"]')?.value || "10:00"
      const ends = this.hasActivityEndsAtTarget ? this.activityEndsAtTarget.value : starts
      this.activityEffectTarget.textContent = `${label} will run from ${starts} to ${ends}.`
    }
  }

  estimateRelativeRange(afterPeriod, duration) {
    const rows = Array.from(this.element.querySelectorAll('.es-schedule-timeline__item[data-classification="ordinary_teaching"]'))
    const match = rows.find((row) => Number(row.dataset.periodUnit) === afterPeriod)
    if (!match) return null
    const timeText = match.querySelector(".es-schedule-timeline__times")?.textContent || ""
    const parts = timeText.match(/(\d{2}:\d{2})/g) || []
    const end = parts[1] || parts[0]
    if (!end) return null
    return { starts: end, ends: this.addMinutes(end, duration) }
  }

  syncActivityForm() {
    const type = this.selectedActivityType()
    const label = this.hasActivityLabelTarget ? this.activityLabelTarget.value.trim() : ""
    const placement = this.element.querySelector('input[name="activity_placement"]:checked')?.value || "relative"
    let valid = !!type
    let message = ""

    if (type === "custom" && !label) {
      valid = false
      message = "Give this custom activity a name."
    }

    if (placement === "relative") {
      const duration = Number(this.hasActivityDurationTarget ? this.activityDurationTarget.value : 0)
      if (!Number.isFinite(duration) || duration < 1) {
        valid = false
        message = message || "Enter a duration of at least 1 minute."
      }
    } else {
      const starts = this.element.querySelector('[name="activity_starts_at"]')?.value
      const duration = Number(this.hasFixedDurationTarget ? this.fixedDurationTarget.value : 0)
      if (!starts) {
        valid = false
        message = message || "Choose a start time."
      }
      if (!Number.isFinite(duration) || duration < 1) {
        valid = false
        message = message || "Enter a duration of at least 1 minute."
      }
      this.syncFixedEnds()
    }

    if (this.hasActivitySubmitTarget) this.activitySubmitTarget.disabled = !valid
    if (message) this.showActivityAlert(message)
    else this.clearActivityAlert()
  }

  showActivityAlert(message) {
    if (!this.hasActivityAlertTarget) return
    this.activityAlertTarget.hidden = false
    this.activityAlertTarget.textContent = message
  }

  clearActivityAlert() {
    if (!this.hasActivityAlertTarget) return
    this.activityAlertTarget.hidden = true
    this.activityAlertTarget.textContent = ""
  }

  commitActivity(event) {
    event.preventDefault()
    this.syncActivityForm()
    if (this.hasActivitySubmitTarget && this.activitySubmitTarget.disabled) return

    const type = this.selectedActivityType()
    if (!type) {
      this.showActivityAlert("Choose an activity type first.")
      return
    }

    const placement = this.element.querySelector('input[name="activity_placement"]:checked')?.value || "relative"
    const label = (this.hasActivityLabelTarget && this.activityLabelTarget.value.trim()) || this.defaultLabel(type)
    if (type === "custom" && !label) {
      this.showActivityAlert("Give this custom activity a name.")
      return
    }

    const classification = ["worship", "sports", "reading"].includes(type) ? "custom" : type
    const editId = this.hasActivityEditIdTarget ? this.activityEditIdTarget.value : ""
    const activity = {
      id: editId || crypto.randomUUID(),
      classification,
      label
    }

    if (placement === "relative") {
      activity.placement_rule = "relative_after_period"
      activity.after_period = Number(this.hasAfterPeriodTarget ? this.afterPeriodTarget.value : 2) || 2
      activity.duration_minutes = Number(this.hasActivityDurationTarget ? this.activityDurationTarget.value : 15) || 15
    } else {
      this.syncFixedEnds()
      activity.placement_rule = "fixed"
      activity.starts_at = this.element.querySelector('[name="activity_starts_at"]')?.value || "10:00"
      activity.ends_at = this.hasActivityEndsAtTarget
        ? this.activityEndsAtTarget.value
        : (this.element.querySelector('[name="activity_ends_at"]')?.value || "10:20")
      activity.duration_minutes = Number(this.hasFixedDurationTarget ? this.fixedDurationTarget.value : 20) || 20
    }

    this.mutateDocument(() => {
      const activities = this.readActivities()
      const index = activities.findIndex((row) => String(row.id) === String(activity.id))
      if (index >= 0) activities[index] = activity
      else activities.push(activity)
      this.writeActivities(activities)
    })

    this.closeActivityDialog(event.currentTarget)
  }

  closeActivityDialog(fromEl) {
    const dialogHost = fromEl?.closest?.("[data-controller~='dialog']")
      || this.element.querySelector("[data-controller~='dialog']")
    dialogHost?.querySelector('[data-action*="dialog#close"]')?.click()
  }

  defaultLabel(type) {
    return ({
      assembly: "Assembly",
      break: "Morning break",
      meal: "Lunch",
      registration: "Registration",
      worship: "Worship",
      sports: "Sports",
      reading: "Quiet reading",
      arrival: "Arrival",
      dismissal: "Dismissal",
      custom: "Activity"
    })[type] || "Activity"
  }

  refreshPeriodOptions() {
    if (!this.hasAfterPeriodTarget) return
    const rows = Array.from(this.element.querySelectorAll('.es-schedule-timeline__item[data-classification="ordinary_teaching"]'))
    if (!rows.length) return
    const current = this.afterPeriodTarget.value
    const options = rows.map((row) => {
      const unit = row.dataset.periodUnit
      const label = row.querySelector(".es-schedule-timeline__label")?.textContent?.trim() || `Period ${unit}`
      const times = (row.querySelector(".es-schedule-timeline__times")?.textContent || "").replace(/\s+/g, " ").trim()
      return { value: unit, text: times ? `${label} · ${times}` : label }
    }).filter((opt) => opt.value)
    if (!options.length) return
    this.afterPeriodTarget.innerHTML = options
      .map((opt) => `<option value="${opt.value}">${this.escapeHtml(opt.text)}</option>`)
      .join("")
    if (options.some((opt) => opt.value === current)) this.afterPeriodTarget.value = current
  }

  escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
  }

  addMinutes(hhmm, minutes) {
    const [h, m] = String(hhmm || "00:00").split(":").map((n) => Number(n) || 0)
    const total = Math.max(0, (h * 60) + m + Number(minutes || 0))
    const hh = String(Math.floor(total / 60) % 24).padStart(2, "0")
    const mm = String(total % 60).padStart(2, "0")
    return `${hh}:${mm}`
  }

  minutesBetween(start, end) {
    if (!start || !end) return null
    const [sh, sm] = String(start).split(":").map((n) => Number(n) || 0)
    const [eh, em] = String(end).split(":").map((n) => Number(n) || 0)
    return ((eh * 60) + em) - ((sh * 60) + sm)
  }

  undo(event) {
    event.preventDefault()
    if (this._history.length < 2) return
    const current = this._history.pop()
    this._future.push(current)
    this.restoreSnapshot(this._history[this._history.length - 1])
    this.syncHistoryButtons()
    this._dirty = true
    this.syncDirtyStatus()
  }

  redo(event) {
    event.preventDefault()
    if (!this._future.length) return
    const next = this._future.pop()
    this._history.push(next)
    this.restoreSnapshot(next)
    this.syncHistoryButtons()
    this._dirty = true
    this.syncDirtyStatus()
  }

  mutateDocument(mutator) {
    mutator()
    this._dirty = true
    this.pushHistory()
    this.queuePreview()
    this.syncDirtyStatus()
  }

  pushHistory() {
    if (this._restoring) return
    const snap = this.snapshot()
    const prev = this._history[this._history.length - 1]
    if (prev && JSON.stringify(prev) === JSON.stringify(snap)) return
    this._history.push(snap)
    if (this._history.length > this._historyLimit) this._history.shift()
    this._future = []
    this.syncHistoryButtons()
  }

  snapshot() {
    return {
      activities: this.readActivities(),
      form: this.serializeFormFields()
    }
  }

  restoreSnapshot(snap) {
    this._restoring = true
    try {
      this.writeActivities(snap.activities || [])
      Object.entries(snap.form || {}).forEach(([name, value]) => {
        const fields = this.element.querySelectorAll(`[name="${CSS.escape(name)}"]`)
        fields.forEach((field, index) => {
          if (field.type === "checkbox" || field.type === "radio") {
            field.checked = Array.isArray(value) ? value.map(String).includes(field.value) : field.value === String(value)
          } else {
            field.value = Array.isArray(value) ? (value[index] ?? "") : value
          }
        })
      })
      this.queuePreview()
    } finally {
      this._restoring = false
    }
  }

  syncHistoryButtons() {
    if (this.hasUndoBtnTarget) this.undoBtnTarget.disabled = this._history.length < 2
    if (this.hasRedoBtnTarget) this.redoBtnTarget.disabled = this._future.length === 0
  }

  syncDirtyStatus() {
    if (!this.hasDirtyStatusTarget) return
    const text = this._dirty ? "Unsaved changes" : "All changes saved"
    const state = this._dirty ? "dirty" : "clean"
    this.dirtyStatusTargets.forEach((el) => {
      el.textContent = text
      el.dataset.state = state
    })
  }

  serializeFormFields() {
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return {}
    const data = {}
    new FormData(form).forEach((value, key) => {
      if (["activities_json", "authenticity_token", "_method"].includes(key)) return
      if (key.startsWith("activity_")) return
      if (Object.prototype.hasOwnProperty.call(data, key)) {
        data[key] = [].concat(data[key], value)
      } else {
        data[key] = value
      }
    })
    return data
  }

  readActivities() {
    if (!this.hasActivitiesJsonTarget) return []
    try { return JSON.parse(this.activitiesJsonTarget.value || "[]") } catch (_) { return [] }
  }

  writeActivities(list) {
    if (this.hasActivitiesJsonTarget) this.activitiesJsonTarget.value = JSON.stringify(list)
  }


  queuePreview(event) {
    if (this.isTransientEditorInteraction(event)) return
    if (this.modeValue === "create" && event?.target?.name === "schedule[education_level_ids][]" && event.target.selectedOptions?.length) {
      const allLevels = this.element.querySelector("#schedule_all_levels")
      if (allLevels) allLevels.checked = false
    }
    if (event?.target?.id === "activity_label") this._labelTouched = true
    if (event?.target?.name === "activity_starts_at" || event?.target?.id === "activity_fixed_duration") {
      this.syncFixedEnds()
      this.syncActivityEffect()
      this.syncActivityForm()
    }
    this.syncDayEnvelope()
    this.syncSaveButton()
    if (this._timer) window.clearTimeout(this._timer)
    this._timer = window.setTimeout(() => this.fetchPreview(), 280)
  }

  syncDayEnvelope() {
    // Create mode has no separate school-open fields — lesson bounds are the day window.
    // Edit mode may keep an earlier/later envelope when arrival/dismissal activities exist;
    // the server align_day_envelope step remains authoritative there.
    if (this.modeValue !== "create") return
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return
    const starts = form.querySelector('[name="schedule[teaching_starts_at]"]')?.value?.trim()
    const ends = form.querySelector('[name="schedule[teaching_ends_at]"]')?.value?.trim()
    const opens = form.querySelector('[name="schedule[opens_at]"]')
    const closes = form.querySelector('[name="schedule[closes_at]"]')
    if (starts && opens) opens.value = starts
    if (ends && closes) closes.value = ends
  }

  syncSaveButton() {
    if (!this.hasSaveTarget) return
    if (this.modeValue !== "create") {
      this.saveTarget.disabled = false
      this.saveTarget.removeAttribute("aria-disabled")
      return
    }

    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return

    const name = form.querySelector('[name="schedule[name]"]')?.value?.trim()
    const allLevels = !!form.querySelector("#schedule_all_levels")?.checked
    const levelSelect = form.querySelector('select[name="schedule[education_level_ids][]"]')
    const levelChecks = form.querySelectorAll('input[name="schedule[education_level_ids][]"]:checked')
    const hasLevels = (levelSelect && Array.from(levelSelect.selectedOptions || []).length > 0) || levelChecks.length > 0
    const weekdays = form.querySelectorAll('input[name="schedule[weekdays][]"]:checked').length
    const starts = form.querySelector('[name="schedule[teaching_starts_at]"]')?.value?.trim()
    const ends = form.querySelector('[name="schedule[teaching_ends_at]"]')?.value?.trim()
    const approach = form.querySelector('input[name="schedule[approach]"]:checked')?.value
      || form.querySelector('input[name="schedule[approach]"][type="hidden"]')?.value
      || "structured"
    const lessonMinutes = Number(form.querySelector('[name="schedule[ordinary_lesson_minutes]"]')?.value)
    const transitionMinutes = Number(form.querySelector('[name="schedule[transition_minutes]"]')?.value || 0)
    const windowOk = !!starts && !!ends && starts < ends
    const structuredOk = approach === "flexible" || (Number.isFinite(lessonMinutes) && lessonMinutes > 0 && lessonMinutes <= 180)
    const transitionOk = !Number.isFinite(transitionMinutes) || (transitionMinutes >= 0 && transitionMinutes <= 60)
    const previewHost = this.hasPreviewTarget ? this.previewTarget.querySelector("[data-preview-valid]") : null
    const previewOk = !previewHost || previewHost.dataset.previewValid !== "false"

    const ok = !!name && weekdays > 0 && (allLevels || hasLevels) && windowOk && structuredOk && transitionOk && previewOk
    this.saveTarget.disabled = !ok
    this.saveTarget.setAttribute("aria-disabled", ok ? "false" : "true")
  }

  async fetchPreview() {
    if (!this.previewUrlValue) return
    const form = this.hasFormTarget ? this.formTarget : this.element.querySelector("form")
    if (!form) return

    this.syncDayEnvelope()
    const sequence = this.sequenceValue + 1
    this.sequenceValue = sequence
    const epoch = ++this._previewEpoch

    const body = new FormData(form)
    body.delete("_method")
    Array.from(body.keys()).filter((key) => key.startsWith("activity_")).forEach((key) => body.delete(key))
    body.set("sequence", String(sequence))
    const starts = body.get("schedule[teaching_starts_at]")
    const ends = body.get("schedule[teaching_ends_at]")
    if (starts) body.set("schedule[opens_at]", starts)
    if (ends) body.set("schedule[closes_at]", ends)

    try {
      const response = await fetch(this.previewUrlValue, {
        method: "POST",
        headers: {
          Accept: "text/vnd.turbo-stream.html, text/html",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
        },
        body,
        credentials: "same-origin"
      })
      if (!response.ok) return
      const contentType = response.headers.get("content-type") || ""
      const html = await response.text()
      // Drop stale responses after the body is read so out-of-order previews cannot win.
      if (sequence !== this.sequenceValue || epoch !== this._previewEpoch) return
      if (contentType.includes("turbo-stream") && window.Turbo) {
        window.Turbo.renderStreamMessage(html)
        window.setTimeout(() => {
          this.syncSaveButton()
          this.refreshPeriodOptions()
          this.syncActivityEffect()
        }, 0)
      } else if (this.hasPreviewTarget) {
        this.previewTarget.innerHTML = html
        this.syncSaveButton()
        this.refreshPeriodOptions()
        this.syncActivityEffect()
      } else {
        this.syncSaveButton()
        this.refreshPeriodOptions()
      }
    } catch (_) {
      // Keep last good preview; do not disable save solely for transport failure.
      this.syncSaveButton()
    }
  }
}

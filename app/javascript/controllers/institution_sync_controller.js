import { Controller } from "@hotwired/stimulus"
import { getCableConsumer, resetCableConsumer } from "cable"

const INSTITUTION_INVALIDATIONS = new Set([
  "institution.school.updated",
  "institution.school.created",
  "institution.campus.changed",
  "institution.people.changed",
  "institution.academic.structure.changed",
  "platform.audit.recorded",
  "platform.file.available",
  "platform.demo.ping"
])

const DIRECTORY_PATH_PATTERN = /\/workspace\/(students|staff_members|guardians|class_sections|academic_years|campuses)/

// Subscribes to InstitutionStreamChannel and soft-refreshes authorized workspace views.
export default class extends Controller {
  static targets = ["banner", "refreshButton"]
  static values = {
    schoolId: String,
    campusBoundaryId: String,
    lastSeq: { type: Number, default: 0 }
  }

  connect() {
    this.seenEventIds = new Set()
    this.pendingInvalidation = false
    if (!this.schoolIdValue) return

    this.subscribe()
    this.boundVisibility = this.onVisibility.bind(this)
    document.addEventListener("visibilitychange", this.boundVisibility)
  }

  disconnect() {
    document.removeEventListener("visibilitychange", this.boundVisibility)
    this.unsubscribe()
  }

  subscribe() {
    this.unsubscribe()
    this.subscription = getCableConsumer().subscriptions.create(
      {
        channel: "InstitutionStreamChannel",
        school_id: this.schoolIdValue
      },
      {
        received: (envelope) => this.handleEnvelope(envelope),
        disconnected: () => this.scheduleReconnect(),
        rejected: () => {
          resetCableConsumer()
        }
      }
    )
  }

  unsubscribe() {
    if (this.subscription) {
      this.subscription.unsubscribe()
      this.subscription = null
    }
    clearTimeout(this.reconnectTimer)
  }

  scheduleReconnect() {
    clearTimeout(this.reconnectTimer)
    this.reconnectTimer = setTimeout(() => {
      this.subscribe()
      this.requestReconcile()
    }, 1500)
  }

  requestReconcile() {
    if (!this.subscription) return
    this.subscription.perform("reconcile", { after_seq: this.lastSeqValue })
  }

  onVisibility() {
    if (document.visibilityState === "visible") {
      this.requestReconcile()
    }
  }

  handleEnvelope(envelope) {
    if (!envelope) return
    if (envelope.type === "reconcile") {
      this.applyReconcilePayload(envelope)
      return
    }

    this.processInvalidationEvent(envelope)
  }

  applyReconcilePayload(envelope) {
    if (!envelope || envelope.type !== "reconcile" || !Array.isArray(envelope.events)) return

    envelope.events
      .map((event) => this.normalizeEnvelope(event))
      .filter(Boolean)
      .sort((a, b) => (a.stream_seq || 0) - (b.stream_seq || 0))
      .forEach((event) => this.processInvalidationEvent(event))
  }

  processInvalidationEvent(envelope) {
    const normalized = this.normalizeEnvelope(envelope)
    if (!normalized) return
    if (this.seenEventIds.has(normalized.event_id)) return

    this.seenEventIds.add(normalized.event_id)
    if (normalized.stream_seq && normalized.stream_seq > this.lastSeqValue) {
      this.lastSeqValue = normalized.stream_seq
    }

    if (!INSTITUTION_INVALIDATIONS.has(normalized.event_type)) return
    if (!this.eventAppliesToViewer(normalized)) return

    this.queueInvalidation()
  }

  normalizeEnvelope(envelope) {
    const eventId = envelope.event_id || envelope.eventId
    if (!eventId) return null

    return {
      event_id: eventId,
      event_type: envelope.event_type || envelope.eventType,
      stream_seq: Number(envelope.stream_seq ?? envelope.streamSeq ?? 0),
      campus_id: envelope.campus_id || envelope.campusId || null
    }
  }

  eventAppliesToViewer(envelope) {
    const boundary = this.campusBoundaryIdValue
    if (!boundary) return true
    if (!envelope.campus_id) return true
    return envelope.campus_id.toString() === boundary.toString()
  }

  queueInvalidation() {
    if (!this.shouldRefreshCurrentView()) return

    if (this.pageHasUnsavedEdits()) {
      this.pendingInvalidation = true
      this.showBanner()
      return
    }

    this.refreshCurrentView()
  }

  shouldRefreshCurrentView() {
    const path = window.location.pathname
    if (path === "/workspace" || path.endsWith("/workspace")) return true
    return DIRECTORY_PATH_PATTERN.test(path)
  }

  pageHasUnsavedEdits() {
    return Array.from(document.querySelectorAll("form")).some((form) => {
      if (form.dataset.institutionSyncIgnore !== undefined) return false
      return Array.from(form.elements).some((element) => {
        if (element.disabled || element.type === "hidden" || element.type === "submit") return false
        if (element.type === "checkbox" || element.type === "radio") {
          return element.checked !== element.defaultChecked
        }
        return element.value !== element.defaultValue
      })
    })
  }

  showBanner() {
    if (!this.hasBannerTarget) return
    this.bannerTarget.hidden = false
    this.bannerTarget.setAttribute("role", "status")
  }

  hideBanner() {
    if (!this.hasBannerTarget) return
    this.bannerTarget.hidden = true
  }

  refresh(event) {
    event?.preventDefault()
    this.pendingInvalidation = false
    this.hideBanner()
    this.refreshCurrentView()
  }

  refreshCurrentView() {
    window.Turbo.visit(window.location.href, { action: "replace" })
  }
}
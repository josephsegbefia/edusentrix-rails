import { Controller } from "@hotwired/stimulus"

const PRIORITY = {
  fees: { slug: "finance", name: "Finance", why: "Clarify collections and outstanding balances." },
  schedule: { slug: "timetable", name: "Timetable", why: "Bring calmer rhythm to the school week." },
  families: { slug: "connect", name: "Connect", why: "Organize announcements and family conversations." },
  learning: { slug: "academics", name: "Academics", why: "Keep assessments and progress clearer." },
  intake: { slug: "admissions", name: "Admissions", why: "Welcome families with an organized journey." },
  presence: { slug: "attendance", name: "Attendance", why: "Understand who is present and who needs attention." }
}

const SECONDARY_BY_TYPE = {
  primary: PRIORITY.presence,
  secondary: PRIORITY.schedule,
  early: PRIORITY.intake,
  group: PRIORITY.fees
}

export default class extends Controller {
  static targets = ["type", "priority", "result"]

  connect() {
    this.update()
  }

  update() {
    const primary = PRIORITY[this.priorityTarget.value] || PRIORITY.fees
    let secondary = SECONDARY_BY_TYPE[this.typeTarget.value] || PRIORITY.families
    if (secondary.slug === primary.slug) {
      secondary = primary.slug === "finance" ? PRIORITY.families : PRIORITY.fees
    }
    const typeLabel = this.typeTarget.selectedOptions[0]?.textContent || "your school"
    this.resultTarget.innerHTML = `
      <div class="es-mkt-schools-result__card">
        <p class="es-mkt-ui-card__eyebrow">Suggested starting point</p>
        <h3>${primary.name}</h3>
        <p>${primary.why}</p>
        <p><a class="es-mkt-text-link" href="/solutions/${primary.slug}">Explore ${primary.name}</a></p>
      </div>
      <div class="es-mkt-schools-result__card">
        <p class="es-mkt-ui-card__eyebrow">Also consider</p>
        <h3>${secondary.name}</h3>
        <p>Often helpful for ${typeLabel.toLowerCase()} building momentum.</p>
        <p><a class="es-mkt-text-link" href="/solutions/${secondary.slug}">Explore ${secondary.name}</a></p>
      </div>
    `
  }
}

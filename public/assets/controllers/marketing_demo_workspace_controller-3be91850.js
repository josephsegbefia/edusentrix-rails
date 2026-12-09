import { Controller } from "@hotwired/stimulus"

const ROLES = {
  owner: {
    metrics: [
      { label: "Campuses", value: "3" },
      { label: "Collection", value: "86%" },
      { label: "Attendance", value: "94%" }
    ],
    focus: ["Multi-campus performance overview", "Financial visibility without spreadsheet hunting", "Staffing attention cues"],
    activity: ["Ridge campus fees trending up · Today", "2 schools need staffing review · Yesterday"]
  },
  admin: {
    metrics: [
      { label: "Students", value: "842" },
      { label: "Staff", value: "61" },
      { label: "Admissions", value: "18" }
    ],
    focus: ["Student and staff records", "Admissions activity", "Upcoming school events"],
    activity: ["12 new admission applications · Today", "Staff orientation Friday 09:00 · Upcoming"]
  },
  bursar: {
    metrics: [
      { label: "Collected", value: "GHS 84k" },
      { label: "Outstanding", value: "GHS 12k" },
      { label: "Reconciled", value: "97%" }
    ],
    focus: ["Fee collection progress", "Outstanding balances", "Recent payment reconciliation"],
    activity: ["Mobile money batch reconciled · Today", "12 families with balances due · Today"]
  },
  teacher: {
    metrics: [
      { label: "Classes", value: "5" },
      { label: "Present", value: "96%" },
      { label: "Tasks", value: "4" }
    ],
    focus: ["Today’s lessons", "Class attendance", "Assessment follow-ups"],
    activity: ["Science practical — Period 3 · Today", "Mark homework for JHS 2A · Due"]
  }
}

export default class extends Controller {
  static targets = ["tab", "metrics", "focus", "activity"]

  connect() {
    this.role = "owner"
    this.render()
  }

  select(event) {
    this.role = event.currentTarget.dataset.role
    this.render()
  }

  render() {
    this.tabTargets.forEach((tab) => tab.classList.toggle("is-active", tab.dataset.role === this.role))
    const data = ROLES[this.role] || ROLES.owner
    this.metricsTarget.innerHTML = data.metrics
      .map((m) => `<article><p>${m.label}</p><strong>${m.value}</strong></article>`)
      .join("")
    this.focusTarget.innerHTML = data.focus.map((item) => `<li><strong>${item}</strong></li>`).join("")
    this.activityTarget.innerHTML = data.activity.map((item) => `<li><strong>${item}</strong></li>`).join("")
  }
}

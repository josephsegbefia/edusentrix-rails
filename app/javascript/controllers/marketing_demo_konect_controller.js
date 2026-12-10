import { Controller } from "@hotwired/stimulus"

const ROLES = {
  parent: {
    title: "Parent home",
    items: [
      { label: "Announcement", body: "Sports day this Saturday · Whole school" },
      { label: "Academics", body: "Science project due Thursday" },
      { label: "Attendance", body: "Present today · JHS 2A" },
      { label: "Fees", body: "Current term balance settled" },
      { label: "Activity", body: "Parent briefing · Monday" }
    ]
  },
  teacher: {
    title: "Teacher day",
    items: [
      { label: "Schedule", body: "Math · 08:20 · Room 12" },
      { label: "Class", body: "JHS 2A attendance ready" },
      { label: "Tasks", body: "Mark homework · Due today" },
      { label: "Message", body: "Office confirmed sports-day helpers" }
    ]
  },
  admin: {
    title: "School office",
    items: [
      { label: "Announcement", body: "Draft: term calendar update" },
      { label: "Inbox", body: "4 family enquiries assigned" },
      { label: "Community", body: "PTA evening logistics" },
      { label: "Ops", body: "Staff orientation Friday" }
    ]
  }
}

export default class extends Controller {
  static targets = ["tab", "screen"]

  connect() {
    this.role = "parent"
    this.render()
  }

  select(event) {
    this.role = event.currentTarget.dataset.role
    this.render()
  }

  render() {
    this.tabTargets.forEach((tab) => tab.classList.toggle("is-active", tab.dataset.role === this.role))
    const data = ROLES[this.role] || ROLES.parent
    this.screenTarget.innerHTML = `
      <p class="es-mkt-phone__label">Konect · Your community</p>
      <h3>${data.title}</h3>
      <ul>${data.items.map((item) => `<li><strong>${item.label}</strong><span>${item.body}</span></li>`).join("")}</ul>
    `
  }
}

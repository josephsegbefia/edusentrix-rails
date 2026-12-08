import { Controller } from "@hotwired/stimulus"

const SUBJECTS = {
  math: {
    status: "Ready for review",
    chart: [
      { label: "Quiz", value: 78 },
      { label: "HW", value: 84 },
      { label: "Test", value: 72 },
      { label: "Exam", value: 80 }
    ],
    assessments: [
      { title: "Algebra quiz", meta: "Average 78% · 28 marked" },
      { title: "Mid-term test", meta: "Average 72% · Released draft" }
    ],
    report: [
      { label: "Continuous assessment", value: "81%" },
      { label: "Examination", value: "80%" },
      { label: "Overall", value: "B+" },
      { label: "Teacher comment", value: "Steady progress in problem solving." }
    ]
  },
  science: {
    status: "In marking",
    chart: [
      { label: "Lab", value: 88 },
      { label: "Quiz", value: 76 },
      { label: "Project", value: 82 },
      { label: "Exam", value: 79 }
    ],
    assessments: [
      { title: "Practical lab", meta: "Average 88% · 27 marked" },
      { title: "Science project", meta: "Average 82% · Review pending" }
    ],
    report: [
      { label: "Continuous assessment", value: "84%" },
      { label: "Examination", value: "79%" },
      { label: "Overall", value: "A-" },
      { label: "Teacher comment", value: "Curious and consistent in practicals." }
    ]
  },
  english: {
    status: "Approved",
    chart: [
      { label: "Essay", value: 74 },
      { label: "Oral", value: 86 },
      { label: "Comprehension", value: 80 },
      { label: "Exam", value: 77 }
    ],
    assessments: [
      { title: "Composition", meta: "Average 74% · Released" },
      { title: "Oral reading", meta: "Average 86% · Released" }
    ],
    report: [
      { label: "Continuous assessment", value: "80%" },
      { label: "Examination", value: "77%" },
      { label: "Overall", value: "B+" },
      { label: "Teacher comment", value: "Strong oral confidence; keep writing practice." }
    ]
  }
}

export default class extends Controller {
  static targets = ["subject", "status", "chart", "assessments", "report"]

  connect() {
    this.render()
  }

  changeSubject() {
    this.render()
  }

  render() {
    const data = SUBJECTS[this.subjectTarget.value] || SUBJECTS.math
    this.statusTarget.textContent = data.status
    this.chartTarget.innerHTML = data.chart
      .map((bar) => `<div class="es-mkt-dash__bar"><span style="--bar:${bar.value}"></span><em>${bar.label}</em></div>`)
      .join("")
    this.assessmentsTarget.innerHTML = data.assessments
      .map((row) => `<li><strong>${row.title}</strong><span>${row.meta}</span></li>`)
      .join("")
    this.reportTarget.innerHTML = `<h3>Sample report card</h3><p class="es-mkt-demo__hint">Fictional learner · JHS 2A</p>${data.report
      .map((row) => `<div class="es-mkt-demo__report-row"><span>${row.label}</span><strong>${row.value}</strong></div>`)
      .join("")}`
  }
}

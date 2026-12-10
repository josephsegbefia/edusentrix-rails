import { Controller } from "@hotwired/stimulus"

const DAYS = ["Mon", "Tue", "Wed", "Thu", "Fri"]
const PERIODS = ["08:20", "09:10", "10:20", "11:10", "13:00"]

const CLASSES = {
  jhs2a: {
    grid: {
      Mon: ["Math", "English", "Science", "Break", "Social"],
      Tue: ["English", "Math", "PE", "Break", "Science"],
      Wed: ["Science", "Math", "English", "Break", "ICT"],
      Thu: ["Math", "Social", "English", "Break", "Science"],
      Fri: ["English", "Science", "Math", "Break", "Art"]
    }
  },
  jhs2b: {
    grid: {
      Mon: ["English", "Math", "ICT", "Break", "Science"],
      Tue: ["Math", "Science", "English", "Break", "Social"],
      Wed: ["PE", "English", "Math", "Break", "Science"],
      Thu: ["Science", "Math", "English", "Break", "ICT"],
      Fri: ["Math", "English", "Art", "Break", "Science"]
    }
  }
}

export default class extends Controller {
  static targets = ["klass", "conflict", "grid", "note"]

  connect() {
    this.render()
  }

  changeClass() {
    this.render()
  }

  toggleConflict() {
    this.render()
  }

  render() {
    const data = CLASSES[this.klassTarget.value] || CLASSES.jhs2a
    const showConflict = this.conflictTarget.checked
    let html = `<div class="es-mkt-tt__row es-mkt-tt__head"><span></span>${DAYS.map((d) => `<span>${d}</span>`).join("")}</div>`
    PERIODS.forEach((period, index) => {
      html += `<div class="es-mkt-tt__row"><span class="es-mkt-tt__time">${period}</span>`
      DAYS.forEach((day) => {
        let subject = data.grid[day][index]
        let klass = subject === "Break" ? "is-break" : `is-${subject.toLowerCase()}`
        if (showConflict && day === "Wed" && index === 1 && subject === "Math") {
          subject = "Math · clash"
          klass = "is-conflict"
        }
        html += `<span class="es-mkt-tt__cell ${klass}">${subject}</span>`
      })
      html += "</div>"
    })
    this.gridTarget.innerHTML = html
    this.noteTarget.textContent = showConflict
      ? "This example highlights two lessons competing for the same teacher. Review the affected slots before sharing the schedule."
      : "Choose a class to explore its school week."
  }
}

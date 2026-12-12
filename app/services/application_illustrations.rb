# frozen_string_literal: true

# Authenticated-application illustration catalogue.
# Intentionally separate from marketing/illustrations — never reuse marketing scenes.
module ApplicationIllustrations
  ROOT = "application/illustrations"
  MANIFEST = {
    "school-setup-welcome" => {
      file: "school-setup-welcome.webp",
      purpose: "School Owner welcome / setup panel",
      style: "editorial hand-drawn, African educational context"
    },
    "institutional-management" => {
      file: "institutional-management.webp",
      purpose: "Organisation / school / campus empty or overview accents",
      style: "editorial hand-drawn, institutional records"
    },
    "team-invitations" => {
      file: "team-invitations.webp",
      purpose: "Team and invitations empty states",
      style: "editorial hand-drawn, collaboration"
    },
    "empty-notifications" => {
      file: "empty-notifications.webp",
      purpose: "Notifications empty state",
      style: "editorial hand-drawn, calm bell motif"
    },
    "empty-tasks" => {
      file: "empty-tasks.webp",
      purpose: "Task centre empty state",
      style: "editorial hand-drawn, checklist motif"
    },
    "empty-records" => {
      file: "empty-records.webp",
      purpose: "Generic empty institutional records",
      style: "editorial hand-drawn, records folder"
    },
    "setup-completion" => {
      file: "setup-completion.webp",
      purpose: "Setup checklist complete celebration accent",
      style: "editorial hand-drawn, restrained celebration"
    },
    "empty-academic-years" => {
      file: "empty-academic-years.webp",
      purpose: "Academic years empty state",
      style: "flat vector, calendar / year planner scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-school-week" => {
      file: "empty-school-week.webp",
      purpose: "School week / daily schedules empty state",
      style: "flat vector, weekly planner / schedule blocks scene",
      origin: "ED2-07S-R1 (aligned with academic calendar empty art)"
    },
    "empty-education-levels" => {
      file: "empty-education-levels.webp",
      purpose: "Education levels empty / configure accent",
      style: "flat vector, staged learning path scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-classes" => {
      file: "empty-classes.webp",
      purpose: "Classes / streams empty state",
      style: "flat vector, classroom groups scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-subjects" => {
      file: "empty-subjects.webp",
      purpose: "Subjects catalogue empty state",
      style: "flat vector, curriculum books scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-students" => {
      file: "empty-students.webp",
      purpose: "Students directory empty state",
      style: "flat vector, enrolment welcome scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-guardians" => {
      file: "empty-guardians.webp",
      purpose: "Guardians empty state",
      style: "flat vector, family / school partnership scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-staff" => {
      file: "empty-staff.webp",
      purpose: "Teachers & staff empty state",
      style: "flat vector, teacher assignment handoff scene",
      origin: "scene-specific v2 (invitations style)"
    },
    "empty-search" => {
      file: "empty-search.webp",
      purpose: "Empty search results accent",
      style: "editorial hand-drawn, calm magnifying glass",
      origin: "ED2-04-H2 generated original"
    }
  }.freeze

  module_function

  def path(key)
    entry = MANIFEST[key.to_s]
    raise ArgumentError, "Unknown application illustration: #{key}" unless entry

    "#{ROOT}/#{entry[:file]}"
  end

  def available?(key)
    entry = MANIFEST[key.to_s]
    return false unless entry

    Rails.root.join("app/assets/images", ROOT, entry[:file]).exist?
  end

  def keys
    MANIFEST.keys
  end
end

# frozen_string_literal: true

module Scheduling
  # Creates draft routines from visual editor documents (ED2-07S-R1 quick create / save).
  class RoutineFactory
    def initialize(school:, actor:)
      @school = school
      @actor = actor
    end

    def create_draft!(document)
      doc = EditorDocument.from_hash(document)
      findings = EditorDocument.validate(doc)
      raise ArgumentError, findings.first.message if findings.any?(&:error?)

      preview = EditorPreview.new(school: @school, document: doc).call
      raise ArgumentError, preview.findings.find(&:error?).message if preview.findings.any?(&:error?)

      SchedulingRoutine.transaction do
        routine = SchedulingRoutine.create!(
          organisation_id: @school.organisation_id,
          school: @school,
          name: doc["name"].to_s.strip,
          status: "draft",
          approach: doc["approach"].to_s == "flexible" ? "flexible" : "structured",
          timezone: @school.timezone,
          opens_at_local: doc["opens_at"].presence || doc["teaching_starts_at"],
          closes_at_local: doc["closes_at"].presence || doc["teaching_ends_at"],
          teaching_starts_at_local: doc["teaching_starts_at"],
          teaching_ends_at_local: doc["teaching_ends_at"],
          ordinary_lesson_minutes: doc["ordinary_lesson_minutes"].to_i.nonzero? || 40,
          transition_minutes: doc["transition_minutes"].to_i,
          metadata: {
            "editor_mode" => "visual_r1",
            "editor_document" => doc,
            "contract" => "ed2-07s.1"
          }
        )

        persist_intervals!(routine, preview.intervals)
        persist_assignments!(routine, doc)
        routine
      end
    end

    def update_draft!(routine, document, expected_lock_version: nil)
      raise ArgumentError, "only draft or ready routines can be updated in place" unless routine.status.in?(%w[draft ready])
      raise RoutineEditor::StaleRevision, "stale routine revision" if expected_lock_version && routine.lock_version != expected_lock_version.to_i

      doc = EditorDocument.from_hash(document)
      findings = EditorDocument.validate(doc)
      raise ArgumentError, findings.first.message if findings.any?(&:error?)

      preview = EditorPreview.new(school: @school, document: doc).call
      raise ArgumentError, preview.findings.find(&:error?).message if preview.findings.any?(&:error?)

      SchedulingRoutine.transaction do
        locked = SchedulingRoutine.lock.find(routine.id)
        if expected_lock_version && locked.lock_version != expected_lock_version.to_i
          raise RoutineEditor::StaleRevision, "stale routine revision"
        end

        locked.update!(
          name: doc["name"].to_s.strip,
          approach: doc["approach"].to_s == "flexible" ? "flexible" : "structured",
          opens_at_local: doc["opens_at"].presence || doc["teaching_starts_at"],
          closes_at_local: doc["closes_at"].presence || doc["teaching_ends_at"],
          teaching_starts_at_local: doc["teaching_starts_at"],
          teaching_ends_at_local: doc["teaching_ends_at"],
          ordinary_lesson_minutes: doc["ordinary_lesson_minutes"].to_i.nonzero? || 40,
          transition_minutes: doc["transition_minutes"].to_i,
          status: locked.status == "ready" ? "draft" : locked.status,
          metadata: locked.metadata.merge(
            "editor_mode" => "visual_r1",
            "editor_document" => doc,
            "contract" => "ed2-07s.1"
          )
        )
        locked.intervals.delete_all
        persist_intervals!(locked, preview.intervals)
        locked.assignments.where(status: "active").find_each { |a| a.update!(status: "archived", effective_to: Date.current) }
        persist_assignments!(locked, doc)
        locked
      end
    end

    private

    def persist_intervals!(routine, intervals)
      Array(intervals).each_with_index do |row, idx|
        routine.intervals.create!(
          classification: row[:classification] || row["classification"],
          label: row[:label] || row["label"],
          starts_at_local: row[:starts_at_local] || row["starts_at_local"],
          ends_at_local: row[:ends_at_local] || row["ends_at_local"],
          duration_minutes: row[:duration_minutes] || row["duration_minutes"],
          placement_rule: row[:placement_rule] || row["placement_rule"] || "fixed",
          placement_payload: row[:placement_payload] || row["placement_payload"] || {},
          period_unit: row[:period_unit] || row["period_unit"],
          merged_block: row[:merged_block] || row["merged_block"] || {},
          position: idx,
          provenance: row[:provenance] || row["provenance"] || "derived"
        )
      end
    end

    def persist_assignments!(routine, doc)
      weekdays = Array(doc["weekdays"]).map(&:to_i)
      level_ids = Array(doc["education_level_ids"]).reject(&:blank?)
      campus_id = doc["campus_id"].presence
      all_levels = ActiveModel::Type::Boolean.new.cast(doc["all_levels"])

      targets = if all_levels || level_ids.empty?
        [ { education_level_id: nil, campus_id: campus_id } ]
      else
        level_ids.map { |id| { education_level_id: id, campus_id: campus_id } }
      end

      targets.each do |target|
        routine.assignments.create!(
          organisation_id: @school.organisation_id,
          school: @school,
          campus_id: target[:campus_id],
          education_level_id: target[:education_level_id],
          class_section_id: nil,
          weekdays: weekdays,
          status: "active",
          effective_from: Date.current
        )
      end
    end
  end
end

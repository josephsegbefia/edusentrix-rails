# frozen_string_literal: true

module Academics
  # Canonical academic-year lifecycle. Ordinary attribute updates must not
  # activate/archive years — use these methods instead.
  class AcademicYearLifecycle
    class Error < StandardError; end

    ALLOWED_TRANSITIONS = {
      "draft" => %w[active archived],
      "active" => %w[archived],
      "archived" => %w[draft]
    }.freeze

    def initialize(organisation:, school:, actor: nil)
      @organisation = organisation
      @school = school
      @actor = actor
    end

    def activate!(year, archive_others: true)
      year = @school.academic_years.find(year.id)
      assert_transition!(year, "active")
      validate_dates!(year)

      ActiveRecord::Base.transaction do
        AcademicYear.where(school_id: @school.id).lock.load
        year.reload
        active_others = AcademicYear.where(school_id: @school.id, status: "active").where.not(id: year.id)
        if archive_others
          active_others.find_each { |other| other.update!(status: "archived") }
        elsif active_others.exists?
          raise Error, "Another academic year is already active. Archive it first or confirm replacement."
        end
        year.update!(status: "active")
      end
      year
    end

    def archive!(year)
      year = @school.academic_years.find(year.id)
      assert_transition!(year, "archived")
      year.update!(status: "archived")
      year
    end

    def reopen_draft!(year)
      year = @school.academic_years.find(year.id)
      assert_transition!(year, "draft")
      year.update!(status: "draft")
      year
    end

    def update_attributes!(year, attrs)
      year = @school.academic_years.find(year.id)
      safe = attrs.to_h.symbolize_keys.except(:status)
      if attrs.to_h.key?("status") || attrs.to_h.key?(:status)
        raise Error, "Use activate/archive lifecycle actions to change academic year status"
      end

      starts_on = safe[:starts_on].present? ? Date.parse(safe[:starts_on].to_s) : year.starts_on
      ends_on = safe[:ends_on].present? ? Date.parse(safe[:ends_on].to_s) : year.ends_on
      raise Error, "End date must be on or after start date" if ends_on < starts_on

      if (starts_on != year.starts_on || ends_on != year.ends_on) && year.academic_periods.exists?
        rows = year.academic_periods.order(:position, :starts_on).map { |period| PeriodPlanner.period_row_from(period) }
        period_errors = PeriodPlanner.validate_rows(rows, year_starts: starts_on, year_ends: ends_on)
        raise Error, period_errors.to_sentence if period_errors.any?
      end

      year.update!(safe.merge(starts_on: starts_on, ends_on: ends_on))
      year
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end

    private

    def assert_transition!(year, target)
      allowed = ALLOWED_TRANSITIONS.fetch(year.status, [])
      return if year.status == target
      raise Error, "Cannot move academic year from #{year.status} to #{target}" unless allowed.include?(target)
    end

    def validate_dates!(year)
      raise Error, "End date must be on or after start date" if year.ends_on < year.starts_on
    end
  end
end

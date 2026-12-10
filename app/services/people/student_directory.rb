# frozen_string_literal: true

module People
  # School-scoped student directory query, tabs, filters, and stats from real records.
  # Fee defaulters / top performers stay empty until Finance / Academics solutions persist data.
  class StudentDirectory
    # Finance / Academics operational tabs are omitted until those solutions
    # are implemented, entitled, and authorized — no placeholder zero metrics.
    TABS = [
      { key: "all", label: "All Students", icon: "users", description: "Full directory" },
      { key: "by-class", label: "By Class", icon: "layout", description: "Grouped by current class" },
      { key: "unplaced", label: "Unplaced", icon: "map-pin", description: "No active enrolment" },
      { key: "recent", label: "Recently Added", icon: "clock", description: "Newest records first" },
      { key: "alumni", label: "Alumni", icon: "graduation-cap", description: "Alumni status" }
    ].freeze


    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(
      :student,
      :class_name,
      :level_name,
      :campus_name,
      :enrolled_on,
      :is_new
    )

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent, :available)

    def initialize(school:, organisation:, params: {}, relation: nil)
      @school = school
      @organisation = organisation
      @params = normalize_params(params)
      @relation = relation
    end


    def tab
      key = @params[:tab].to_s
      TABS.any? { |tab| tab[:key] == key } ? key : "all"
    end

    def view
      VIEWS.include?(@params[:view].to_s) ? @params[:view].to_s : "cards"
    end

    def filters_open?
      ActiveModel::Type::Boolean.new.cast(@params[:filters]) || advanced_filters_active?
    end

    def page
      @params[:page].to_i.clamp(1, total_pages)
    end

    def q
      @params[:q].to_s.strip.presence
    end

    def status
      value = @params[:status].to_s
      Student::STATUSES.include?(value) ? value : nil
    end

    def gender
      @params[:gender].to_s.strip.presence
    end

    def campus_id
      @params[:campus_id].presence
    end

    def education_level_id
      @params[:education_level_id].presence
    end

    def class_section_id
      @params[:class_section_id].presence
    end

    def enrolled_from
      parse_date(@params[:enrolled_from])
    end

    def enrolled_to
      parse_date(@params[:enrolled_to])
    end

    def stats
      [
        Stat.new("total", "Total Students", base_scope.where.not(status: "archived").count, "All non-archived records", "graduation-cap", "teal", true),
        Stat.new("active", "Active", base_scope.where(status: "active").count, "Active student records", "check-square", "blue", true),
        Stat.new("unplaced", "Unplaced", unplaced_count, "No active academic enrolment", "map-pin", "amber", true),
        Stat.new("new_this_month", "New This Month", new_this_month_count, "Created this calendar month", "user-plus", "emerald", true)
      ]
    end


    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= begin
        records = page_scope.includes(:primary_campus, enrolments: [ :campus, { class_placements: { class_section: :education_level } } ]).to_a
        records.map { |student| present_row(student) }
      end
    end

    def grouped_by_class
      rows.group_by { |row| row.class_name.presence || "No class assigned" }
    end

    def solution_gated_tab?
      false
    end

    def solution_gate_copy
      {}
    end


    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Status: #{status.humanize}", clear: { status: nil } } if status.present?
      chips << { label: "Gender: #{gender.humanize}", clear: { gender: nil } } if gender.present?
      if campus_id.present?
        name = @school.campuses.find_by(id: campus_id)&.display_name || "Campus"
        chips << { label: "Campus: #{name}", clear: { campus_id: nil } }
      end
      if education_level_id.present?
        name = EducationLevel.where(school_id: @school.id).find_by(id: education_level_id)&.name || "Level"
        chips << { label: "Level: #{name}", clear: { education_level_id: nil } }
      end
      if class_section_id.present?
        name = ClassSection.where(school_id: @school.id).find_by(id: class_section_id)&.name || "Class"
        chips << { label: "Class: #{name}", clear: { class_section_id: nil } }
      end
      chips << { label: "From #{enrolled_from}", clear: { enrolled_from: nil } } if enrolled_from
      chips << { label: "To #{enrolled_to}", clear: { enrolled_to: nil } } if enrolled_to
      chips
    end

    def export_relation
      filtered_scope.includes(
        :primary_campus,
        enrolments: [ :campus, { class_placements: { class_section: :education_level } } ]
      ).order(:family_name, :given_name)
    end

    def query_params(overrides = {})
      base = {
        tab: tab,
        view: view,
        q: q,
        status: status,
        gender: gender,
        campus_id: campus_id,
        education_level_id: education_level_id,
        class_section_id: class_section_id,
        enrolled_from: enrolled_from&.iso8601,
        enrolled_to: enrolled_to&.iso8601,
        filters: filters_open? ? "1" : nil,
        page: page
      }
      base.merge(overrides).compact_blank
    end

    private

    def base_scope
      @relation || Student.where(organisation_id: @organisation.id, school_id: @school.id)
    end


    def filtered_scope
      return Student.none if solution_gated_tab?

      scope = base_scope
      scope = apply_tab(scope)
      scope = apply_search(scope) if q.present?
      scope = scope.where(status: status) if status.present? && tab != "alumni"
      scope = scope.where("LOWER(COALESCE(gender, '')) = ?", gender.downcase) if gender.present?
      scope = scope.where(primary_campus_id: campus_id) if campus_id.present?
      scope = filter_by_class_section(scope) if class_section_id.present?
      scope = filter_by_education_level(scope) if education_level_id.present?
      scope = filter_by_enrolment_dates(scope)
      scope
    end

    def apply_search(scope)
      term = "%#{q.downcase}%"
      class_student_ids = ClassPlacement.current
        .joins(:enrolment, :class_section)
        .where(school_id: @school.id)
        .where("LOWER(class_sections.name) LIKE ?", term)
        .select("enrolments.student_id")

      by_identity = scope.where(
        "LOWER(students.given_name) LIKE :q OR LOWER(students.family_name) LIKE :q OR LOWER(COALESCE(students.other_names, '')) LIKE :q OR LOWER(COALESCE(students.student_identifier, '')) LIKE :q",
        q: term
      )
      by_class = scope.where(id: class_student_ids)
      by_identity.or(by_class)
    end

    def apply_tab(scope)
      case tab
      when "alumni"
        scope.where(status: "alumni")
      when "recent"
        scope.where.not(status: %w[alumni archived])
      when "unplaced"
        scope.where.not(status: "archived").where.not(
          id: Enrolment.active.where(school_id: @school.id).select(:student_id)
        )
      else
        scope.where.not(status: "archived")
      end
    end


    def page_scope
      scope = filtered_scope
      scope = case tab
      when "recent"
        scope.order(created_at: :desc, id: :desc)
      else
        scope.order(:family_name, :given_name, :id)
      end
      scope.offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def filter_by_class_section(scope)
      ids = ClassPlacement.current
        .joins(:enrolment)
        .where(school_id: @school.id, class_section_id: class_section_id)
        .select("enrolments.student_id")
      scope.where(id: ids)
    end

    def filter_by_education_level(scope)
      ids = ClassPlacement.current
        .joins(:enrolment, :class_section)
        .where(school_id: @school.id, class_sections: { education_level_id: education_level_id })
        .select("enrolments.student_id")
      scope.where(id: ids)
    end

    def filter_by_enrolment_dates(scope)
      return scope if enrolled_from.blank? && enrolled_to.blank?

      enrolments = Enrolment.where(school_id: @school.id)
      enrolments = enrolments.where("enrolled_on >= ?", enrolled_from) if enrolled_from
      enrolments = enrolments.where("enrolled_on <= ?", enrolled_to) if enrolled_to
      scope.where(id: enrolments.select(:student_id))
    end

    def new_this_month_count
      range = Time.zone.now.beginning_of_month..Time.zone.now.end_of_month
      base_scope.where(created_at: range).count
    end

    def unplaced_count
      base_scope.where.not(status: "archived").where.not(
        id: Enrolment.active.where(school_id: @school.id).select(:student_id)
      ).count
    end

    def present_row(student)
      enrolment = student.enrolments.select { |e| e.status == "active" }.max_by(&:enrolled_on)
      placement = enrolment&.class_placements&.find { |p| p.status == "current" }
      section = placement&.class_section
      enrolled_on = enrolment&.enrolled_on
      Row.new(
        student,
        section&.name || (enrolment ? "Unassigned class" : "Not enrolled"),
        section&.education_level&.name,
        student.primary_campus&.display_name || enrolment&.campus&.display_name,
        enrolled_on,
        student.created_at.to_date >= 30.days.ago.to_date
      )
    end

    def advanced_filters_active?
      status.present? || gender.present? || campus_id.present? ||
        education_level_id.present? || class_section_id.present? ||
        enrolled_from.present? || enrolled_to.present?
    end

    def parse_date(value)
      return nil if value.blank?

      Date.iso8601(value.to_s)
    rescue ArgumentError
      nil
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(
            :tab, :view, :q, :status, :gender, :campus_id, :education_level_id,
            :class_section_id, :enrolled_from, :enrolled_to, :filters, :page
          ).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end

# frozen_string_literal: true

module Academics
  # School-scoped class directory — V1 Grades directory UX, V2 Classes records.
  class ClassDirectory
    VIEWS = %w[cards table].freeze
    PER_PAGE = 24

    Row = Data.define(
      :section,
      :level_name,
      :level_key,
      :band,
      :band_label,
      :campus_name,
      :year_name,
      :teacher_name,
      :student_count
    )

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(school:, organisation:, params: {}, relation: nil)
      @school = school
      @organisation = organisation
      @params = normalize_params(params)
      @relation = relation
      @student_counts = nil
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
      ClassSection::STATUSES.include?(value) ? value : nil
    end

    def band
      value = @params[:band].to_s
      EducationLevel::BANDS.include?(value) ? value : nil
    end

    def campus_id
      @params[:campus_id].presence
    end

    def academic_year_id
      @params[:academic_year_id].presence
    end

    def education_level_id
      @params[:education_level_id].presence
    end

    def stats
      [
        Stat.new("classes", "Total Classes", base_scope.count, "Across all stages", "layers", "teal"),
        Stat.new("levels", "Education Levels", levels_with_classes_count, "Levels that have classes", "graduation-cap", "blue"),
        Stat.new("students", "Total Students", enrolled_student_count, "Current class placements", "users", "violet")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |section| present_row(section) }
    end

    def grouped_by_band
      rows.group_by { |row| row.band_label }
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Status: #{status.humanize}", clear: { status: nil } } if status.present?
      chips << { label: "Stage: #{Localization::EducationPacks.band_label(band)}", clear: { band: nil } } if band.present?
      if education_level_id.present?
        name = EducationLevel.where(school_id: @school.id).find_by(id: education_level_id)&.name || "Level"
        chips << { label: "Level: #{name}", clear: { education_level_id: nil } }
      end
      if campus_id.present?
        name = @school.campuses.find_by(id: campus_id)&.display_name || "Campus"
        chips << { label: "Campus: #{name}", clear: { campus_id: nil } }
      end
      if academic_year_id.present?
        name = AcademicYear.where(school_id: @school.id).find_by(id: academic_year_id)&.name || "Year"
        chips << { label: "Year: #{name}", clear: { academic_year_id: nil } }
      end
      chips
    end

    def export_relation
      filtered_scope.includes(:campus, :education_level, :academic_year, :class_teacher).order(:name)
    end

    def student_count_for(section_id)
      student_counts[section_id] || 0
    end

    def query_params(overrides = {})
      {
        view: view,
        q: q,
        status: status,
        band: band,
        campus_id: campus_id,
        academic_year_id: academic_year_id,
        education_level_id: education_level_id,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact_blank
    end

    private

    def base_scope
      @relation || ClassSection.where(organisation_id: @organisation.id, school_id: @school.id)
    end

    def filtered_scope
      scope = base_scope.left_joins(:education_level, :campus)
      scope = apply_search(scope) if q.present?
      scope = scope.where(status: status) if status.present?
      scope = scope.where(campus_id: campus_id) if campus_id.present?
      scope = scope.where(academic_year_id: academic_year_id) if academic_year_id.present?
      scope = scope.where(education_level_id: education_level_id) if education_level_id.present?
      scope = scope.where(education_levels: { band: band }) if band.present?
      scope
    end

    def apply_search(scope)
      term = "%#{q.downcase}%"
      scope.where(
        "LOWER(class_sections.name) LIKE :q OR LOWER(COALESCE(class_sections.section_label, '')) LIKE :q OR LOWER(COALESCE(education_levels.name, '')) LIKE :q OR LOWER(COALESCE(education_levels.key, '')) LIKE :q OR LOWER(COALESCE(campuses.display_name, '')) LIKE :q",
        q: term
      )
    end

    def page_scope
      filtered_scope
        .includes(:campus, :education_level, :academic_year, :class_teacher)
        .order(Arel.sql("education_levels.position ASC NULLS LAST, class_sections.name ASC, class_sections.id ASC"))
        .offset((page - 1) * PER_PAGE)
        .limit(PER_PAGE)
    end

    def present_row(section)
      level = section.education_level
      Row.new(
        section,
        level&.name,
        level&.key,
        level&.band,
        Localization::EducationPacks.band_label(level&.band || "other"),
        section.campus&.display_name,
        section.academic_year&.name,
        section.class_teacher&.display_name,
        student_count_for(section.id)
      )
    end

    def student_counts
      @student_counts ||= ClassPlacement.current
        .where(school_id: @school.id)
        .group(:class_section_id)
        .count
    end

    def levels_with_classes_count
      base_scope.distinct.count(:education_level_id)
    end

    def enrolled_student_count
      ClassPlacement.current.where(school_id: @school.id).count
    end

    def advanced_filters_active?
      status.present? || band.present? || campus_id.present? ||
        academic_year_id.present? || education_level_id.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(
            :view, :q, :status, :band, :campus_id, :academic_year_id,
            :education_level_id, :filters, :page
          ).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end

# frozen_string_literal: true

module Academics
  # School subject catalogue directory — V1 Subject Offerings UX on V2 Subjects.
  # Category comes only from matching country-pack templates (not a DB column).
  # No fabricated curriculum authorities.
  class SubjectDirectory
    VIEWS = %w[cards table].freeze
    PER_PAGE = 48
    CATEGORIES = %w[core foundation elective custom].freeze

    ICONS = {
      /math|numeracy|calculus/i => "activity",
      /science|chemistry|biology|physics/i => "brain",
      /english|language|french|arabic|literac/i => "book-open",
      /art|creative|music|drama/i => "palette",
      /comput|ict|digital/i => "settings",
      /pe|physical|sport|health/i => "activity",
      /history|social|civic|geography|world/i => "map-pin",
      /relig|moral|rme/i => "heart"
    }.freeze

    ACCENTS = %w[violet teal cyan amber rose blue emerald].freeze

    Row = Data.define(
      :subject,
      :category,
      :icon,
      :accent,
      :level_names,
      :bands,
      :class_count,
      :teacher_count,
      :offering_count
    )

    Stat = Data.define(:key, :label, :value, :hint, :icon, :accent)

    def initialize(school:, organisation:, params: {})
      @school = school
      @organisation = organisation
      @params = normalize_params(params)
      @template_categories = nil
      @offering_meta = nil
      @teacher_counts = nil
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
      Subject::STATUSES.include?(value) ? value : nil
    end

    def band
      value = @params[:band].to_s
      EducationLevel::BANDS.include?(value) ? value : nil
    end

    def category
      value = @params[:category].to_s
      CATEGORIES.include?(value) ? value : nil
    end

    def academic_year_id
      @params[:academic_year_id].presence
    end

    def stats
      offerings = offering_scope
      [
        Stat.new("total", "Total Subjects", base_scope.count, "Catalogue entries", "book-open", "violet"),
        Stat.new("active", "Active Subjects", base_scope.where(status: "active").count, "Ready to offer", "check-square", "teal"),
        Stat.new("class_links", "Class Offering Links", offerings.where.not(class_section_id: nil).count, "Offerings assigned to classes", "school", "blue"),
        Stat.new("teachers", "Teachers Assigned", teacher_assignment_scope.select(:staff_member_id).distinct.count, "Teaching subjects", "users", "amber")
      ]
    end

    def total_count
      @total_count ||= filtered_scope.count
    end

    def total_pages
      [ (total_count + PER_PAGE - 1) / PER_PAGE, 1 ].max
    end

    def rows
      @rows ||= page_scope.map { |subject| present_row(subject) }
    end

    def grouped_by_band
      buckets = EducationLevel::BANDS.index_with { |_| [] }
      unoffered = []

      rows.each do |row|
        if row.bands.empty?
          unoffered << row
        else
          row.bands.each { |band_key| buckets[band_key] << row if buckets.key?(band_key) }
        end
      end

      groups = EducationLevel::BANDS.filter_map do |band_key|
        next if buckets[band_key].empty?

        {
          key: band_key,
          label: Localization::EducationPacks.band_label(band_key),
          rows: buckets[band_key].uniq { |row| row.subject.id }
        }
      end
      if unoffered.any?
        groups << { key: "unoffered", label: "Not offered yet", rows: unoffered }
      end
      groups
    end

    def active_filter_chips
      chips = []
      chips << { label: "Search: #{q}", clear: { q: nil } } if q.present?
      chips << { label: "Status: #{status.humanize}", clear: { status: nil } } if status.present?
      chips << { label: "Stage: #{Localization::EducationPacks.band_label(band)}", clear: { band: nil } } if band.present?
      chips << { label: "Category: #{category.humanize}", clear: { category: nil } } if category.present?
      if academic_year_id.present?
        name = AcademicYear.where(school_id: @school.id).find_by(id: academic_year_id)&.name || "Year"
        chips << { label: "Year: #{name}", clear: { academic_year_id: nil } }
      end
      chips
    end

    def export_relation
      filtered_scope.order(:name)
    end

    def query_params(overrides = {})
      {
        view: view,
        q: q,
        status: status,
        band: band,
        category: category,
        academic_year_id: academic_year_id,
        filters: filters_open? ? "1" : nil,
        page: page
      }.merge(overrides).compact_blank
    end

    def meta_for(subject_id)
      offering_meta[subject_id] || empty_meta
    end

    def teacher_count_for(subject_id)
      teacher_counts[subject_id] || 0
    end

    def row_for(subject)
      present_row(subject)
    end

    private

    def base_scope
      Subject.where(organisation_id: @organisation.id, school_id: @school.id)
    end

    def filtered_scope
      scope = base_scope
      if q.present?
        term = "%#{q.downcase}%"
        scope = scope.where("LOWER(subjects.name) LIKE :q OR LOWER(COALESCE(subjects.code, '')) LIKE :q", q: term)
      end
      scope = scope.where(status: status) if status.present?

      if band.present?
        by_level = offering_scope.joins(:education_level).where(education_levels: { band: band }).select(:subject_id)
        by_class = offering_scope.joins(class_section: :education_level).where(education_levels: { band: band }).select(:subject_id)
        scope = scope.where(id: by_level).or(scope.where(id: by_class))
      elsif academic_year_id.present?
        scope = scope.where(id: offering_scope.select(:subject_id))
      end

      if category.present?
        names = template_categories.select { |_name, cat| cat == category }.keys
        if category == "custom"
          known = template_categories.keys
          scope = scope.where.not("LOWER(subjects.name) IN (?)", known.map(&:downcase))
        else
          scope = scope.where("LOWER(subjects.name) IN (?)", names.map(&:downcase))
        end
      end

      scope
    end

    def page_scope
      filtered_scope.order(:name, :id).offset((page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def present_row(subject)
      meta = meta_for(subject.id)
      cat = template_categories[subject.name.downcase] || "custom"
      Row.new(
        subject,
        cat,
        icon_for(subject.name),
        accent_for(subject),
        meta[:level_names],
        meta[:bands],
        meta[:class_count],
        teacher_count_for(subject.id),
        meta[:offering_count]
      )
    end

    def offering_scope
      scope = SubjectOffering.where(school_id: @school.id).active
      scope = scope.where(academic_year_id: academic_year_id) if academic_year_id.present?
      scope
    end

    def teacher_assignment_scope
      scope = TeachingAssignment.where(school_id: @school.id, status: "active").where.not(subject_id: nil)
      scope = scope.where(academic_year_id: academic_year_id) if academic_year_id.present?
      scope
    end

    def offering_meta
      @offering_meta ||= begin
        rows = offering_scope.includes(:education_level, class_section: :education_level).to_a
        grouped = rows.group_by(&:subject_id)
        grouped.transform_values do |offerings|
          levels = offerings.filter_map { |o| o.education_level || o.class_section&.education_level }.uniq
          {
            level_names: levels.sort_by { |level| [ level.position, level.name ] }.map(&:name).uniq,
            bands: levels.map(&:band).uniq,
            class_count: offerings.count { |o| o.class_section_id.present? },
            offering_count: offerings.size
          }
        end
      end
    end

    def teacher_counts
      @teacher_counts ||= teacher_assignment_scope.group(:subject_id).count("DISTINCT staff_member_id")
    end

    def empty_meta
      { level_names: [], bands: [], class_count: 0, offering_count: 0 }
    end

    def template_categories
      @template_categories ||= Localization::EducationPacks.subject_templates_for(@school.country_code)
        .to_h { |template| [ template.name.downcase, template.category ] }
    end

    def icon_for(name)
      ICONS.each { |pattern, icon| return icon if name.match?(pattern) }
      "book-open"
    end

    def accent_for(subject)
      ACCENTS[subject.name.bytes.sum % ACCENTS.size]
    end

    def advanced_filters_active?
      status.present? || band.present? || category.present? || academic_year_id.present?
    end

    def normalize_params(params)
      raw =
        if params.respond_to?(:permit)
          params.permit(:view, :q, :status, :band, :category, :academic_year_id, :filters, :page).to_h
        else
          params.to_h
        end
      raw.with_indifferent_access
    end
  end
end

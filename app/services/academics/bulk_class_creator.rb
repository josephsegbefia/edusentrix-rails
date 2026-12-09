# frozen_string_literal: true

module Academics
  # V1-inspired bulk class/stream creation. Preview is non-persistent; create! is
  # transactional and skips duplicates by (academic_year, campus, name).
  class BulkClassCreator
    class Error < StandardError; end

    Proposal = Data.define(:education_level_id, :education_level_name, :name, :capacity, :duplicate)

    def initialize(organisation:, school:)
      @organisation = organisation
      @school = school
    end

    def preview(academic_year:, campus:, level_configs:, naming: "letters", default_capacity: nil)
      year = @school.academic_years.find(academic_year.id)
      campus_record = @school.campuses.find(campus.id)
      proposals = []

      Array(level_configs).each do |config|
        config = config.deep_stringify_keys
        level = @school.education_levels.active.find(config.fetch("education_level_id"))
        count = [ config["stream_count"].to_i, 1 ].max
        names = expand_names(
          naming: config["naming"].presence || naming,
          count: count,
          custom_suffixes: Array(config["custom_suffixes"]),
          level_name: level.name
        )
        names.each do |full_name|
          duplicate = ClassSection.exists?(academic_year_id: year.id, campus_id: campus_record.id, name: full_name)
          proposals << Proposal.new(
            level.id,
            level.name,
            full_name,
            config["capacity"].presence || default_capacity,
            duplicate
          )
        end
      end
      proposals
    end

    def create!(academic_year:, campus:, level_configs:, naming: "letters", default_capacity: nil, class_teacher_id: nil, idempotency_key: nil)
      proposals = preview(
        academic_year: academic_year,
        campus: campus,
        level_configs: level_configs,
        naming: naming,
        default_capacity: default_capacity
      )
      raise Error, "No classes to create" if proposals.empty?

      teacher = class_teacher_id.present? ? @school.staff_members.find(class_teacher_id) : nil
      created = []
      ActiveRecord::Base.transaction do
        # Idempotency is duplicate-name skip within (year, campus, name). Do not reuse
        # StudentRegistrationDraft as a ledger for bulk-class creation.
        proposals.reject(&:duplicate).each do |proposal|
          created << ClassSection.create!(
            organisation: @organisation,
            school: @school,
            campus: campus,
            academic_year: academic_year,
            education_level_id: proposal.education_level_id,
            name: proposal.name,
            capacity: proposal.capacity,
            class_teacher: teacher,
            status: "active"
          )
        end

        if teacher
          assigner = TeachingAssigner.new(organisation: @organisation, school: @school)
          created.each { |section| assigner.sync_class_teacher!(class_section: section, staff_member: teacher) }
        end
      end
      { created: created, skipped_duplicates: proposals.count(&:duplicate), total_proposed: proposals.size }
    rescue ActiveRecord::RecordInvalid => error
      raise Error, error.record.errors.full_messages.to_sentence
    end


    def suggest_name(level_name:, academic_year:, campus:)
      existing_names = ClassSection.where(academic_year_id: academic_year.id, campus_id: campus.id)
        .where("name ILIKE ?", "#{ActiveRecord::Base.sanitize_sql_like(level_name)} %")
        .pluck(:name)
      used = existing_names.filter_map { |name| name.to_s.delete_prefix("#{level_name} ").strip.presence }
      suffix = next_letter_suffix(used)
      "#{level_name} #{suffix}"
    rescue StandardError
      "#{level_name} A"
    end

    private

    def expand_names(naming:, count:, custom_suffixes:, level_name:)
      suffixes =
        case naming.to_s
        when "numbers"
          (1..count).map(&:to_s)
        when "custom"
          list = custom_suffixes.map { |s| s.to_s.strip }.reject(&:blank?)
          while list.size < count
            list << "Group #{list.size + 1}"
          end
          list.first(count)
        else
          count.times.map { |i| ("A".ord + i).chr }
        end
      suffixes.map { |suffix| "#{level_name} #{suffix}" }
    end

    def next_letter_suffix(used)
      letters = ("A".."Z").to_a
      letters.find { |letter| used.exclude?(letter) } || "A"
    end
  end
end


# frozen_string_literal: true

module Institutions
  # Templates vs institutional configuration. Never activates the full pack unless chosen.
  class EducationLevelConfigurator
    class Error < StandardError; end

    def initialize(school:)
      @school = school
    end

    def templates
      Localization::EducationPacks.levels_for(@school.country_code)
    end

    def templates_by_band
      templates.group_by(&:band)
    end

    def preview(selected_keys:)
      keys = Array(selected_keys).map(&:to_s).uniq
      templates.select { |level| keys.include?(level.key) }.map do |level|
        existing = EducationLevel.find_by(school_id: @school.id, key: level.key)
        {
          "key" => level.key,
          "name" => level.name,
          "band" => level.band,
          "position" => level.position,
          "already_configured" => existing.present?,
          "status" => existing&.status
        }
      end
    end

    def activate!(selected_keys:)
      rows = preview(selected_keys: selected_keys)
      raise Error, "Select at least one education level" if rows.empty?

      activated = []
      ActiveRecord::Base.transaction do
        rows.each do |row|
          record = EducationLevel.find_or_initialize_by(school_id: @school.id, key: row["key"])
          record.organisation_id = @school.organisation_id
          record.country_code = @school.country_code
          record.name = row["name"]
          record.band = row["band"]
          record.position = row["position"]
          record.status = "active"
          record.save!
          activated << record
        end
      end
      activated
    end

    def archive!(level)
      raise Error, "Level not found" unless level.school_id == @school.id
      if ClassSection.where(education_level_id: level.id).exists?
        raise Error, "Cannot archive #{level.name}: classes still reference this level. Archive or reassign those classes first."
      end
      level.update!(status: "archived")
    end

    def create_custom!(name:, band: "other")
      raise Error, "Name is required" if name.to_s.strip.blank?

      key = "custom_#{name.to_s.parameterize.underscore}"
      key = "#{key}_#{SecureRandom.hex(2)}" if EducationLevel.exists?(school_id: @school.id, key: key)
      position = (@school.education_levels.maximum(:position) || 0) + 1
      EducationLevel.create!(
        organisation_id: @school.organisation_id,
        school: @school,
        country_code: @school.country_code,
        key: key,
        name: name.to_s.strip,
        band: band,
        position: position,
        status: "active"
      )
    end
  end
end

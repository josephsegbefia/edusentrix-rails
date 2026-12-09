# frozen_string_literal: true

module Institutions
  # Backward-compatible helper for isolated tests only.
  # Production/dev UX must use EducationLevelConfigurator with explicit selection.
  class EducationLevelSeeder
    def self.seed_for_school!(school, keys: nil)
      configurator = EducationLevelConfigurator.new(school: school)
      selected = keys.presence || configurator.templates.map(&:key)
      configurator.activate!(selected_keys: selected)
    end
  end
end

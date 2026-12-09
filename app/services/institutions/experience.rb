# frozen_string_literal: true

module Institutions
  # Presentation helper for adaptive institutional UX.
  # Governance mode is persisted — never inferred solely from school count.
  # Membership scope still trims what a given actor sees.
  class Experience
    MODES = %w[
      independent_single_campus
      independent_multi_campus
      educational_organisation
    ].freeze

    def initialize(organisation:, membership:, school: nil, gate: nil)
      @organisation = organisation
      @membership = membership
      @school = school
      @gate = gate
    end

    def governance_mode
      @organisation.governance_mode.to_s.presence || "independent_school"
    end

    def educational_organisation?
      governance_mode == "educational_organisation"
    end

    def independent_school?
      !educational_organisation?
    end

    def organisation_scoped?
      @membership.scope_type == "organisation"
    end

    def school_scoped?
      @membership.scope_type == "school"
    end

    def campus_scoped?
      @membership.scope_type == "campus"
    end

    def school_count
      @school_count ||= @organisation.schools.where(status: %w[active suspended]).count
    end

    def campus_count
      return 0 if @school.blank?

      @campus_count ||= @school.campuses.where(status: %w[active suspended]).count
    end

    def multi_campus?
      campus_count > 1
    end

    def single_campus?
      campus_count <= 1
    end

    # Actor-facing presentation mode (after membership trimming).
    def presentation_mode
      if show_organisation_management?
        "educational_organisation"
      elsif multi_campus?
        "independent_multi_campus"
      else
        "independent_single_campus"
      end
    end

    def show_organisation_nav?
      return false unless allow?("school.settings.manage")
      return false unless educational_organisation?
      organisation_scoped?
    end

    def show_schools_directory?
      return false unless allow?("school.settings.manage")
      return false unless educational_organisation?
      organisation_scoped?
    end

    def show_school_profile_nav?
      return false if @school.blank?
      return false unless allow?("school.settings.manage")
      return true if independent_school?
      # School-scoped (or campus) admin inside an educational organisation.
      !organisation_scoped?
    end

    def show_campuses_nav?
      return false unless allow?("campuses.manage")
      return false if @school.blank? && !organisation_scoped?
      return true if organisation_scoped? && educational_organisation?
      multi_campus?
    end

    def show_organisation_management?
      educational_organisation? && organisation_scoped?
    end

    def show_all_schools_shortcut?
      show_schools_directory?
    end

    def show_campuses_shortcut?
      show_campuses_nav? || (allow?("campuses.manage") && multi_campus?)
    end

    def consolidate_campus_into_profile?
      independent_school? && single_campus? && @school.present?
    end

    def show_expansion_panel?
      independent_school? && @school.present?
    end

    def can_add_campus?
      allow?("campuses.manage")
    end

    private

    def allow?(permission)
      return true if @gate.nil?

      @gate.allow?(permission)
    end
  end
end

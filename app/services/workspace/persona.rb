# frozen_string_literal: true

module Workspace
  # Presentation persona derived from institutional membership roles.
  # Persona is NOT authorization — Authorization::Gate remains authoritative.
  class Persona
    KEYS = %w[
      organisation_owner
      school_owner
      school_administrator
      bursar
      admissions_officer
      teacher
      librarian
      general_staff
      parent_guardian
      student
      independent_learner
      unknown
    ].freeze

    PRIORITY = {
      "organisation_owner" => 100,
      "school_owner" => 90,
      "school_administrator" => 80,
      "bursar" => 70,
      "admissions_officer" => 60,
      "teacher" => 50,
      "librarian" => 40,
      "general_staff" => 30,
      "parent_guardian" => 20,
      "student" => 10,
      "independent_learner" => 5,
      "unknown" => 0
    }.freeze

    def initialize(membership:)
      @membership = membership
      @role_keys = Array(membership&.role_assignments).map(&:role_key).uniq
    end

    def key
      @key ||= @role_keys.max_by { |role| PRIORITY.fetch(role, 0) } || "unknown"
    end

    def label
      Authorization::RoleCatalogue.label_for(key)
    end

    def role_keys
      @role_keys
    end

    def owner?
      role_keys.intersect?(%w[organisation_owner school_owner])
    end

    def administrator?
      role_keys.include?("school_administrator") && !owner?
    end

    def management?
      owner? || administrator? || role_keys.intersect?(%w[bursar admissions_officer])
    end

    def teacher?
      role_keys.include?("teacher")
    end

    def teacher_primary?
      teacher? && !management? && !owner?
    end

    def guardian?
      role_keys.include?("parent_guardian")
    end

    def bursar?
      role_keys.include?("bursar")
    end

    def presentation
      return :owner if owner?
      return :administrator if administrator?
      return :bursar if bursar?
      return :teacher if teacher_primary?
      return :guardian if guardian?

      :staff
    end
  end
end

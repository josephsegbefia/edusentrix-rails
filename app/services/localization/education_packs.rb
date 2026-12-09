# frozen_string_literal: true

module Localization
  # Country-pack education structures. Pack data is configuration — not a
  # universal hard-coded domain assumption (e.g. Ghana terms stay in GH pack).
  module EducationPacks
    Level = Data.define(:key, :name, :band, :position)

    GHANA_LEVELS = [
      Level.new("creche", "Creche", "early_childhood", 1),
      Level.new("nursery", "Nursery", "early_childhood", 2),
      Level.new("kg1", "KG 1", "early_childhood", 3),
      Level.new("kg2", "KG 2", "early_childhood", 4),
      Level.new("p1", "Primary 1", "primary", 5),
      Level.new("p2", "Primary 2", "primary", 6),
      Level.new("p3", "Primary 3", "primary", 7),
      Level.new("p4", "Primary 4", "primary", 8),
      Level.new("p5", "Primary 5", "primary", 9),
      Level.new("p6", "Primary 6", "primary", 10),
      Level.new("jhs1", "JHS 1", "junior_secondary", 11),
      Level.new("jhs2", "JHS 2", "junior_secondary", 12),
      Level.new("jhs3", "JHS 3", "junior_secondary", 13),
      Level.new("shs1", "SHS 1", "senior_secondary", 14),
      Level.new("shs2", "SHS 2", "senior_secondary", 15),
      Level.new("shs3", "SHS 3", "senior_secondary", 16)
    ].freeze

    NIGERIA_LEVELS = [
      Level.new("nursery", "Nursery", "early_childhood", 1),
      Level.new("pry1", "Primary 1", "primary", 2),
      Level.new("pry2", "Primary 2", "primary", 3),
      Level.new("pry3", "Primary 3", "primary", 4),
      Level.new("pry4", "Primary 4", "primary", 5),
      Level.new("pry5", "Primary 5", "primary", 6),
      Level.new("pry6", "Primary 6", "primary", 7),
      Level.new("jss1", "JSS 1", "junior_secondary", 8),
      Level.new("jss2", "JSS 2", "junior_secondary", 9),
      Level.new("jss3", "JSS 3", "junior_secondary", 10),
      Level.new("sss1", "SSS 1", "senior_secondary", 11),
      Level.new("sss2", "SSS 2", "senior_secondary", 12),
      Level.new("sss3", "SSS 3", "senior_secondary", 13)
    ].freeze

    SubjectTemplate = Data.define(:name, :category)

    GHANA_SUBJECTS = [
      SubjectTemplate.new("English", "core"),
      SubjectTemplate.new("Mathematics", "core"),
      SubjectTemplate.new("Science", "core"),
      SubjectTemplate.new("Ghanaian Language", "core"),
      SubjectTemplate.new("Creative Arts", "foundation"),
      SubjectTemplate.new("Religious and Moral Education", "foundation"),
      SubjectTemplate.new("Physical Education", "foundation"),
      SubjectTemplate.new("History", "core"),
      SubjectTemplate.new("Our World Our People", "core"),
      SubjectTemplate.new("Computing", "core"),
      SubjectTemplate.new("French", "elective"),
      SubjectTemplate.new("Basic Design and Technology", "elective")
    ].freeze

    NIGERIA_SUBJECTS = [
      SubjectTemplate.new("English Studies", "core"),
      SubjectTemplate.new("Mathematics", "core"),
      SubjectTemplate.new("Basic Science", "core"),
      SubjectTemplate.new("Social Studies", "core"),
      SubjectTemplate.new("Civic Education", "core"),
      SubjectTemplate.new("Cultural and Creative Arts", "foundation"),
      SubjectTemplate.new("Physical & Health Education", "foundation"),
      SubjectTemplate.new("Computer Studies", "elective"),
      SubjectTemplate.new("French", "elective")
    ].freeze

    BAND_LABELS = {
      "early_childhood" => "Early childhood",
      "primary" => "Primary",
      "junior_secondary" => "Junior high / junior secondary",
      "senior_secondary" => "Senior high / senior secondary",
      "other" => "Other"
    }.freeze

    # Country of operation ≠ curriculum. Packs are optional reference templates
    # for supported countries only. Schools may use national, international, or
    # school-defined curricula regardless of country_code.
    PACKS = {
      "GH" => {
        label: "Ghana reference subject templates",
        levels: GHANA_LEVELS,
        subjects: GHANA_SUBJECTS,
        suggested_period_kind: "term",
        suggested_period_count: 3
      },
      "NG" => {
        label: "Nigeria reference subject templates",
        levels: NIGERIA_LEVELS,
        subjects: NIGERIA_SUBJECTS,
        suggested_period_kind: "term",
        suggested_period_count: 3
      }
    }.freeze

    SUPPORTED_CURRICULUM_PACKS = PACKS.keys.freeze
    UNSUPPORTED_NOTE = "No approved curriculum reference pack is published for this country yet. Configure subjects and levels for your school without assuming a national template.".freeze

    module_function

    def levels_for(country_code)
      pack = PACKS[country_code.to_s.upcase]
      pack ? pack[:levels] : []
    end

    def subject_templates_for(country_code)
      pack = PACKS[country_code.to_s.upcase]
      pack ? Array(pack[:subjects]) : []
    end

    def pack_label(country_code)
      PACKS.dig(country_code.to_s.upcase, :label) || "School-defined subject catalogue"
    end

    def pack_supported?(country_code)
      PACKS.key?(country_code.to_s.upcase)
    end

    def curriculum_note_for(country_code)
      code = country_code.to_s.upcase
      if pack_supported?(code)
        "Country of operation (#{code}) is separate from curriculum. These optional templates are a starting point — your school may follow a different national, international, or school-defined curriculum."
      else
        UNSUPPORTED_NOTE
      end
    end

    def band_label(band)
      BAND_LABELS[band.to_s] || band.to_s.humanize
    end

    def suggested_period_kind(country_code)
      PACKS.dig(country_code.to_s.upcase, :suggested_period_kind) || "custom"
    end

    def suggested_period_count(country_code)
      PACKS.dig(country_code.to_s.upcase, :suggested_period_count) || 1
    end

    def metadata_for(country_code)
      code = country_code.to_s.upcase
      pack = PACKS[code]
      return {} unless pack

      {
        "levels" => pack[:levels].map { |level| { "key" => level.key, "name" => level.name, "band" => level.band, "position" => level.position } },
        "subjects" => Array(pack[:subjects]).map { |subject| { "name" => subject.name, "category" => subject.category } },
        "suggested_period_kind" => pack[:suggested_period_kind],
        "suggested_period_count" => pack[:suggested_period_count]
      }
    end
  end
end

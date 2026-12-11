# frozen_string_literal: true

module Solutions
  # Canonical commercial solution catalogue (ED2 product architecture).
  # Core is shared foundation (not a paid solution). Konect is a product interface.
  class Catalogue
    Entry = Data.define(
      :key, :name, :tagline, :description, :icon, :accent,
      :implementation_status, :release_priority, :mandatory_shared_records, :standalone_value
    )

    ENTRIES = [
      Entry.new("timetable", "Timetable", "Organized school schedules",
                "Plan classes, coordinate teachers and publish conflict-aware schedules.",
                "calendar", "#6D28D9", "planned", "P1",
                %w[teachers classes subjects academic_periods],
                "Works without Finance, Academics, or guardian CRM."),
      Entry.new("finance", "Finance", "Fees and collections",
                "Manage fee structures, invoices, payments and reconciliation.",
                "wallet", "#0F766E", "planned", "P1",
                %w[students payers institutional_accounts],
                "Works without Timetable or Academics."),
      Entry.new("academics", "Academics", "Assessment and reporting",
                "Assess, report and progress students with governed results.",
                "graduation-cap", "#1D4ED8", "planned", "P1",
                %w[students classes subjects academic_periods grading_policy],
                "Core academic reference data only."),
      Entry.new("connect", "Connect", "School↔family messaging",
                "Reliable email, SMS and in-app messaging for authorized participants.",
                "message-circle", "#C026D3", "planned", "P1",
                %w[staff guardians],
                "Baseline OTP/invite SMS remains Core — not Connect-gated."),
      Entry.new("admissions", "Admissions", "Applications to enrollment",
                "Receive applications, review offers and enroll new learners.",
                "clipboard-list", "#EA580C", "planned", "P1",
                %w[school_profile],
                "Optional Finance for application fees."),
      Entry.new("attendance", "Attendance", "Student and staff attendance",
                "Capture attendance without requiring a Timetable subscription.",
                "check-square", "#059669", "planned", "P1",
                %w[students staff classes],
                "Works with homeroom or period rules without a published timetable."),
      Entry.new("teaching", "Teaching", "Schemes and lesson coverage",
                "Schemes of work, lesson notes, coverage tracking and resources.",
                "book-open", "#7C3AED", "planned", "P2",
                %w[classes subjects academic_periods],
                "Optional Intelligence drafts later."),
      Entry.new("workforce", "Workforce", "Staff duties and delegations",
                "Expanded staff records, duties and operational delegations.",
                "users", "#334155", "planned", "P2",
                %w[staff],
                "Payroll remains out of initial scope."),
      Entry.new("library", "Library", "Catalog and loans",
                "Catalog, loans and resource tracking for school libraries.",
                "library", "#0E7490", "planned", "P2",
                %w[students staff],
                "Optional Finance for fines."),
      Entry.new("commerce", "Commerce", "School store and supplies",
                "School store, supplies and related commerce workflows.",
                "shopping-bag", "#B45309", "planned", "P2",
                %w[institutional_catalogue],
                "Optional Finance for payments."),
      Entry.new("learn", "Learn", "Student learning product",
                "Distinct learning experience for institutional and independent learners.",
                "sparkles", "#DB2777", "planned", "P0/P2",
                %w[learner_identity],
                "Konect is not a Learn substitute; independent learners are architecture-ready."),
      Entry.new("intelligence", "Intelligence", "Leo and defensive insights",
                "Assisted insights and defensive monitoring when schools are ready.",
                "brain", "#4F46E5", "planned", "P2",
                %w[],
                "Never a prerequisite for core operations.")
    ].freeze

    INDEX = ENTRIES.index_by(&:key).freeze

    class << self
      def all
        ENTRIES
      end

      def fetch(key)
        INDEX.fetch(key.to_s)
      end

      def known?(key)
        INDEX.key?(key.to_s)
      end

      def keys
        INDEX.keys
      end

      def implemented?(key)
        fetch(key).implementation_status == "implemented"
      end

      def available_for_purchase?(key)
        # Purchase requires implementation readiness AND commercial publication.
        # Commercial::ProductCatalogue is authoritative for marketplace purchase controls.
        return false unless Commercial::ImplementationAvailability.implemented?(key)

        product = Commercial::Product.find_by(solution_key: key.to_s)
        product&.purchasable? == true
      end
    end
  end
end

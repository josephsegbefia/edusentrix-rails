# frozen_string_literal: true

module Navigation
  # Centralized workspace navigation. Visibility is driven by permission,
  # entitlement, institutional experience, scope and actual route availability —
  # never by scattered role-name checks in templates.
  # Navigation visibility is not authorization enforcement.
  #
  # Pass workspace: to render Core or a dedicated solution sidebar. Subscribed
  # solutions are opened through Navigation::WorkspaceCatalogue / the switcher,
  # not as ordinary Core menu rows.
  class Registry
    SECTION_LABELS = {
      "primary" => "Overview",
      "teaching" => "Teaching",
      "institution" => "Institution",
      "people" => "People",
      "academic" => "Academic setup",
      "access" => "Team & access",
      "solutions" => "Solutions",
      "ops" => "Updates",
      "workspace" => "Workspace",
      "finance_management" => "Management"
    }.freeze

    Item = Data.define(
      :key, :label, :path, :icon, :section, :permission, :solution_key,
      :requires_implemented_solution, :badge
    )

    def self.section_label(section)
      SECTION_LABELS[section.to_s] || section.to_s.humanize
    end

    def initialize(gate:, helpers:, membership:, organisation:, school:, workspace: nil, request_path: nil)
      @gate = gate
      @helpers = helpers
      @membership = membership
      @organisation = organisation
      @school = school
      @availability = WorkspaceAvailability.new(
        actor: membership&.user,
        membership: membership,
        organisation: organisation,
        school: school,
        gate: gate,
        helpers: helpers
      )
      @workspace = workspace || @availability.current(request_path || @helpers.workspace_path)
      @workspace = WorkspaceCatalogue.core unless @availability.accessible?(@workspace) || @workspace.core?
      @experience = Institutions::Experience.new(
        organisation: organisation,
        membership: membership,
        school: school,
        gate: gate
      )
      @persona = Workspace::Persona.new(membership: membership)
    end

    def experience
      @experience
    end

    def persona
      @persona
    end

    def workspace
      @workspace
    end

    def availability
      @availability
    end

    def items
      catalogue.select { |item| visible?(item) }
    end

    def grouped
      groups = items.group_by(&:section)
      SECTION_LABELS.keys.filter_map { |section| [ section, groups[section] ] if groups.key?(section) }.to_h
    end

    private

    def catalogue
      case @workspace.id
      when "finance"
        finance_workspace_catalogue
      when "timetable"
        timetable_workspace_catalogue
      else
        core_catalogue
      end
    end

    def core_catalogue
      items = [
        Item.new("dashboard", "Home", @helpers.workspace_path, "layout-dashboard", "primary", nil, nil, false, nil)
      ]

      if teacher_primary?
        items.concat(teacher_catalogue)
        items.concat(ops_catalogue)
        return items
      end

      items.concat(institution_catalogue)
      items.concat(academic_catalogue)
      items.concat(people_catalogue)
      items.concat(access_catalogue)
      items.concat(solutions_catalogue)
      items.concat(ops_catalogue)
      items
    end

    def finance_workspace_catalogue
      items = [
        Item.new("finance_overview", "Overview", @helpers.workspace_finance_root_path, "layout-dashboard", "workspace",
                 nil, "finance", false, nil),
        Item.new("finance_inbox", "Finance Inbox", @helpers.workspace_finance_requests_path, "clipboard-list", "workspace",
                 nil, "finance", false, nil),
        Item.new("finance_core", "Core workspace", @helpers.workspace_path, "home", "workspace",
                 nil, nil, false, nil)
      ]
      items.concat(ops_catalogue)
      items
    end

    def timetable_workspace_catalogue
      items = [
        Item.new("timetable_overview", "Overview", @helpers.workspace_timetable_root_path, "calendar", "workspace",
                 nil, "timetable", false, nil),
        Item.new("timetable_core", "Core workspace", @helpers.workspace_path, "home", "workspace",
                 nil, nil, false, nil)
      ]
      items.concat(ops_catalogue)
      items
    end

    def teacher_catalogue
      [
        Item.new("my_classes", "My classes", @helpers.workspace_teaching_classes_path, "presentation", "teaching",
                 "teaching.assignments.read", nil, false, nil),
        Item.new("my_subjects", "My subjects", @helpers.workspace_teaching_subjects_path, "notebook-tabs", "teaching",
                 "teaching.assignments.read", nil, false, nil),
        Item.new("my_students", "My students", @helpers.workspace_teaching_students_path, "graduation-cap", "teaching",
                 "teaching.roster.read", nil, false, nil),
        Item.new("my_profile", "My profile", @helpers.workspace_teaching_profile_path, "user", "teaching",
                 "teaching.profile.manage", nil, false, nil)
      ]
    end

    def institution_catalogue
      items = []
      if @experience.show_organisation_nav?
        items << Item.new("organisation", "Organisation", @helpers.workspace_organisation_path, "landmark", "institution",
                          "school.settings.manage", nil, false, nil)
      end

      if @experience.show_schools_directory?
        items << Item.new("schools", "Schools", @helpers.workspace_schools_path, "school", "institution",
                          "school.settings.manage", nil, false, nil)
      elsif @experience.show_school_profile_nav?
        items << Item.new("school_profile", "School profile", @helpers.workspace_school_path(@school), "school", "institution",
                          "school.settings.manage", nil, false, nil)
      end

      if @experience.show_campuses_nav?
        campus_path = if @school.present?
          @helpers.workspace_campuses_path(school_id: @school.id)
        else
          @helpers.workspace_campuses_path
        end
        items << Item.new("campuses", "Campuses", campus_path, "map-pinned", "institution",
                          "campuses.manage", nil, false, nil)
      end

      if @school.present?
        items << Item.new("communications", "Communications", @helpers.workspace_communications_path, "messages-square", "institution",
                          "communications.history.read", nil, false, nil)
      end
      items
    end

    def academic_catalogue
      [
        Item.new("academic_years", "Academic years", @helpers.workspace_academic_years_path, "calendar-range", "academic",
                 "academics.structure.manage", nil, false, nil),
        Item.new("education_levels", "Education levels", @helpers.workspace_education_levels_path, "layers", "academic",
                 "academics.structure.manage", nil, false, nil),
        Item.new("classes", "Classes", @helpers.workspace_class_sections_path, "presentation", "academic",
                 "academics.structure.manage", nil, false, nil),
        Item.new("subjects", "Subjects", @helpers.workspace_subjects_path, "notebook-tabs", "academic",
                 "academics.structure.manage", nil, false, nil),
        Item.new("school_week", "School week", @helpers.workspace_school_week_root_path, "calendar-check", "academic",
                 "scheduling.week.read", nil, false, nil)
      ]
    end

    def people_catalogue
      [
        Item.new("students", "Students", @helpers.workspace_students_path, "graduation-cap", "people",
                 "people.students.manage", nil, false, nil),
        Item.new("guardians", "Parents & guardians", @helpers.workspace_guardians_path, "contact-round", "people",
                 "people.guardians.manage", nil, false, nil),
        Item.new("staff", "Teachers & staff", @helpers.workspace_staff_members_path, "users-round", "people",
                 "people.staff.manage", nil, false, nil)
      ]
    end

    def access_catalogue
      [
        Item.new("team", "Team & permissions", @helpers.workspace_team_path, "shield-check", "access",
                 "people.memberships.read", nil, false, nil),
        Item.new("invitations", "Invitations", @helpers.workspace_invitations_path, "send", "access",
                 "invitations.sms.manage", nil, false, nil)
      ]
    end

    def solutions_catalogue
      [
        # Marketplace and billing remain Core destinations. Operational solution
        # workspaces are entered through the workspace switcher.
        Item.new("solutions", "Solutions", @helpers.workspace_solutions_path, "layout-grid", "solutions",
                 "billing.subscription.read", nil, false, nil),
        Item.new("billing", "Billing", @helpers.workspace_billing_invoices_path, "file-text", "solutions",
                 "billing.invoices.read", nil, false, nil)
      ]
    end

    def ops_catalogue
      [
        Item.new("notifications", "Notifications", @helpers.workspace_notifications_path, "bell", "ops",
                 "notifications.read", nil, false, nil),
        Item.new("tasks", "Task centre", @helpers.workspace_tasks_path, "list-checks", "ops",
                 "tasks.read", nil, false, nil)
      ]
    end

    def teacher_primary?
      @persona.teacher_primary?
    end

    def finance_access
      @finance_access ||= Finance::Access.new(actor: @membership&.user, membership: @membership, school: @school)
    end

    def visible?(item)
      return false if item.permission.present? && !@gate.allow?(item.permission)

      if %w[academic_years education_levels classes subjects school_week students guardians staff communications].include?(item.key) && @school.blank?
        return false
      end

      if item.key == "school_week"
        return false unless @school.present?
        return true if @gate.allow?("scheduling.week.manage")
        return @gate.allow?("scheduling.week.read")
      end

      if item.key == "finance_overview"
        return finance_access.visible?
      end

      if item.key == "finance_inbox"
        return false unless finance_access.visible?
        return false unless finance_access.allows?("read") || finance_access.allows?("governance")
        # Inbox is meaningful once a book exists; owners still see Overview for setup.
        return ::Finance::Book.for_school(@school).present?
      end

      if item.key == "timetable_overview"
        return false unless @school.present?
        return false unless Timetable::Access.configuration_accessible?(organisation: @organisation, school: @school)
        return true if @gate.allow?("timetable.configure")
        return @gate.allow?("timetable.read")
      end

      if item.solution_key.present? && !%w[finance_overview finance_inbox timetable_overview].include?(item.key)
        return false unless Entitlements::Gate.enabled?(item.solution_key, organisation: @organisation, school: @school)
        return false if item.requires_implemented_solution && !Solutions::Catalogue.implemented?(item.solution_key)
      end

      true
    end
  end
end

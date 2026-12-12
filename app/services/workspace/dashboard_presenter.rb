# frozen_string_literal: true

module Workspace
  # Assembles School Owner overview data from real institutional records.
  class DashboardPresenter
    ChecklistItem = Data.define(:key, :label, :description, :complete, :path, :permission)
    ActivityItem = Data.define(:title, :meta, :icon, :occurred_at)
    StatItem = Data.define(:label, :value, :hint, :icon, :accent, :path)

    ACTIVITY_LABELS = {
      "onboarding.school_provisioned" => "School workspace created",
      "schools.create" => "School created",
      "schools.update" => "School profile updated",
      "campuses.create" => "Campus added",
      "campuses.update" => "Campus updated",
      "invitation.issued" => "Invitation sent",
      "invitation.resent" => "Invitation resent",
      "invitation.accepted" => "Invitation accepted",
      "invitation.revoked" => "Invitation revoked",
      "organisations.update" => "Organisation details updated",
      "auth.sign_in.completed" => "Signed in",
      "auth.registration.completed" => "Account registered",
      "membership.activated" => "Team member activated",
      "membership.suspended" => "Team member suspended",
      "files.upload" => "File uploaded",
      "dev_lab.persona_session.created" => "Demo persona session started",
      "students.register" => "Student registered",
      "students.update" => "Student updated",
      "guardians.create" => "Guardian created",
      "guardians.update" => "Guardian updated",
      "staff_members.create" => "Staff member created",
      "staff_members.update" => "Staff member updated",
      "staff_members.invite" => "Staff invitation prepared",
      "academic_years.create" => "Academic year created",
      "academic_years.update" => "Academic year updated",
      "academic_periods.create" => "Academic period created",
      "class_sections.create" => "Class created",
      "subjects.create" => "Subject created",
      "teaching_assignments.create" => "Teaching assignment saved"
    }.freeze

    RECENT_ACTIVITY_PER_PAGE = 4

    ACTIVITY_ICONS = {
      "onboarding.school_provisioned" => "school",
      "schools.create" => "school",
      "schools.update" => "pencil",
      "campuses.create" => "map-pinned",
      "campuses.update" => "map-pinned",
      "invitation.issued" => "send",
      "invitation.resent" => "send",
      "invitation.accepted" => "user-check",
      "invitation.revoked" => "ban",
      "organisations.update" => "building-2",
      "auth.sign_in.completed" => "log-in",
      "auth.registration.completed" => "user-plus",
      "membership.activated" => "users-round",
      "membership.suspended" => "user-x",
      "files.upload" => "upload",
      "dev_lab.persona_session.created" => "user",
      "students.register" => "graduation-cap",
      "students.update" => "graduation-cap",
      "guardians.create" => "heart",
      "staff_members.create" => "users-round",
      "academic_years.create" => "calendar-range",
      "class_sections.create" => "presentation",
      "subjects.create" => "book-open"
    }.freeze

    def initialize(user:, membership:, organisation:, school:, campus:, gate:, helpers:)
      @user = user
      @membership = membership
      @organisation = organisation
      @school = school
      @campus = campus
      @gate = gate
      @helpers = helpers
    end

    def persona
      @persona ||= Workspace::Persona.new(membership: @membership)
    end

    def administrator_focus?
      persona.administrator?
    end

    def teacher_focus?
      persona.teacher_primary?
    end

    def owner_focus?
      persona.owner?
    end


    def welcome_name
      @user.display_name.to_s.split.first.presence || @user.display_name
    end

    def school_name
      @school&.display_name || @organisation.display_name
    end

    def organisation_name
      @organisation.display_name
    end

    def context_subtitle
      if @school.present? && organisation_name.present? && organisation_name != school_name
        "#{school_name} · #{organisation_name}"
      else
        school_name
      end
    end

    def newly_registered?
      @school.present? && @school.created_at > 14.days.ago && student_like_maturity_signals.zero?
    end

    def next_action
      # Essential institutional setup comes first for Core-only / new schools.
      essential = essential_checklist.find { |item| !item.complete }
      return essential if essential

      checklist.find { |item| !item.complete }
    end

    def welcome_copy
      if teacher_focus?
        return "Your teaching workspace shows classes, subjects and students assigned to you."
      end
      if administrator_focus? && next_action
        return "Focus on day-to-day operations. Next: #{next_action.label.downcase}."
      end
      if newly_registered?
        "Your school workspace is ready. Confirm your school profile, campus, and team — academic setup is available when you need it."
      elsif next_action
        "Continue with: #{next_action.label.downcase}."
      else
        "Here’s a clear view of what’s happening in your authorized school context."
      end
    end


    def experience
      @experience ||= Institutions::Experience.new(
        organisation: @organisation,
        membership: @membership,
        school: @school,
        gate: @gate
      )
    end

    def core_only?
      active_solution_count.zero?
    end

    def essential_checklist
      return [] if teacher_focus?

      keys = if administrator_focus?
        %w[school_profile campus invite_team schools]
      else
        %w[school_profile campus invite_team schools]
      end
      checklist.select { |item| keys.include?(item.key) }
    end


    def optional_interests_checklist
      return [] if teacher_focus?

      checklist.select { |item| item.key == "explore_solutions" }
    end


    def academic_optional?
      true
    end

    def active_entitlements
      return SolutionEntitlement.none unless @gate.allow?("billing.subscription.read")

      scope = SolutionEntitlement.active.where(organisation_id: @organisation.id)
      scope = scope.where(school_id: [ nil, @school.id ]) if @school
      scope.where.not(solution_key: "commercial").order(:solution_key)
    end

    def school_count
      visible_schools.count
    end

    def campus_count
      return 0 if @school.blank? || !@gate.allow?("campuses.manage")

      if resource_scope.restrict_campus?
        resource_scope.relation(Campus).where(status: "active").count
      else
        @school.campuses.where(status: "active").count
      end
    end

    def active_team_count
      Membership.active.where(scope_filter).count
    end

    def pending_invitation_count
      scope = Invitation.pending.where(organisation_id: @organisation.id).where("expires_at > ?", Time.current)
      scope = scope.where(school_id: [ nil, @school.id ]) if @school
      scope.count
    end

    def active_solution_count
      scope = SolutionEntitlement.active.where(organisation_id: @organisation.id)
      scope = scope.where(school_id: [ nil, @school.id ]) if @school
      scope.where.not(solution_key: "commercial").distinct.count(:solution_key)
    end

    def solution_interests
      Array(@school&.solution_interests).presence ||
        Array(@user.onboarding_draft&.payload&.dig("provisioned", "interests")).presence ||
        Array(@user.onboarding_draft&.payload&.dig("solution_interests", "interests")) ||
        []
    end

    def recommended_solutions
      return [] unless @gate.allow?("billing.subscription.read")

      solution_interests.filter_map do |key|
        next unless Solutions::Catalogue.known?(key)

        Solutions::Catalogue.fetch(key)
      end
    end

    def stats
      return teacher_stats if teacher_focus?
      if @school.present?
        school_stats
      else
        organisation_stats
      end
    end


    def student_count
      return 0 if @school.blank? || !@gate.allow?("people.students.manage")

      scoped_active_students.count
    end

    def staff_count
      return 0 if @school.blank? || !@gate.allow?("people.staff.manage")

      resource_scope.relation(StaffMember).where(employment_status: "active").count
    end

    def class_count
      return 0 if @school.blank? || !@gate.allow?("academics.structure.manage")

      scope = resource_scope.relation(ClassSection).where(status: "active")
      scope = scope.where(academic_year_id: current_academic_year.id) if current_academic_year
      scope.count
    end

    def current_academic_year
      return @current_academic_year if defined?(@current_academic_year)
      return @current_academic_year = nil if @school.blank?

      @current_academic_year = AcademicYear.where(school_id: @school.id, status: "active").order(starts_on: :desc).first ||
                               AcademicYear.where(school_id: @school.id).order(starts_on: :desc).first
    end

    def current_academic_period
      return nil if current_academic_year.blank?

      current_academic_year.academic_periods.current.order(:position).first ||
        current_academic_year.academic_periods.upcoming.first
    end

    def checklist
      items = []
      if @school
        items << ChecklistItem.new(
          "school_profile",
          "Confirm school profile",
          "Add contact details and branding so your school looks complete.",
          school_profile_complete?,
          school_profile_complete? ? @helpers.workspace_school_path(@school) : @helpers.workspace_school_path(@school, edit: 1),
          "school.settings.manage"
        )
        campus_path = if experience.consolidate_campus_into_profile?
          @helpers.workspace_school_path(@school)
        else
          @helpers.workspace_campuses_path(school_id: @school.id)
        end
        items << ChecklistItem.new(
          "campus",
          "Confirm a campus",
          "Every school needs at least one active campus site.",
          campus_count.positive?,
          campus_path,
          "campuses.manage"
        )
      else
        items << ChecklistItem.new(
          "schools",
          "Review your schools",
          "Confirm the schools visible in this organisation.",
          school_count.positive?,
          @helpers.workspace_schools_path,
          "school.settings.manage"
        )
      end
      items << ChecklistItem.new(
        "invite_team",
        "Invite a teammate",
        "Bring colleagues into the workspace with the right role.",
        pending_invitation_count.positive? || active_team_count > 1,
        @helpers.new_workspace_invitation_path,
        "invitations.sms.manage"
      )
      # Interests are exploration preferences — never commercial activation.
      items << ChecklistItem.new(
        "explore_solutions",
        "Save solution interests",
        "Mark modules you want to explore. Saving an interest is not activation or a subscription.",
        solution_interests.any?,
        @helpers.workspace_solutions_path,
        "billing.subscription.read"
      )

      items.select { |item| item.permission.blank? || @gate.allow?(item.permission) }
    end

    def academic_setup
      return nil unless @school
      return nil unless @gate.allow?("academics.structure.manage")

      Academics::SetupProgress.new(school: @school, helpers: @helpers)
    end

    def checklist_complete_count
      checklist.count(&:complete)
    end

    def checklist_progress_percent
      return 100 if checklist.empty?

      ((checklist_complete_count.to_f / checklist.size) * 100).round
    end

    def recent_activity_total_count
      return 0 unless @gate.allow?("audit.read")

      @recent_activity_total_count ||= recent_activity_scope.count
    end

    def recent_activity(page: 1)
      return [] unless @gate.allow?("audit.read")

      per_page = RECENT_ACTIVITY_PER_PAGE
      total = recent_activity_total_count
      total_pages = [ (total + per_page - 1) / per_page, 1 ].max
      current_page = page.to_i.clamp(1, total_pages)

      recent_activity_scope
        .offset((current_page - 1) * per_page)
        .limit(per_page)
        .map { |event| present_activity(event) }
    end

    def contributions
      Dashboard::ContributionRegistry.for_context(
        user: @user,
        membership: @membership,
        organisation: @organisation,
        school: @school,
        gate: @gate
      )
    end

    def quick_actions
      return teacher_quick_actions if teacher_focus?

      actions = []
      if @school && @gate.allow?("school.settings.manage") && !administrator_focus?
        actions << { label: "Edit school profile", path: @helpers.workspace_school_path(@school, edit: 1), icon: "pencil" }
      end
      if @school && @gate.allow?("people.students.manage")
        actions << { label: "Register student", path: @helpers.register_workspace_students_path, icon: "graduation-cap" }
      end
      if @school && @gate.allow?("people.staff.manage")
        actions << { label: "Add staff member", path: @helpers.new_workspace_staff_member_path, icon: "user-plus" }
      end
      if @school && @gate.allow?("academics.structure.manage")
        if current_academic_year
          actions << { label: "Add class", path: @helpers.new_workspace_class_section_path, icon: "presentation" }
        else
          actions << { label: "Create academic year", path: @helpers.workspace_academic_years_path, icon: "calendar-range" }
        end
      end
      if @gate.allow?("invitations.sms.manage")
        actions << { label: "Invite teammate", path: @helpers.new_workspace_invitation_path, icon: "send" }
      end
      if @gate.allow?("billing.subscription.read") && !administrator_focus?
        actions << { label: "Browse solutions", path: @helpers.workspace_solutions_path, icon: "layout-grid" }
      elsif @gate.allow?("billing.subscription.read") && administrator_focus?
        actions << { label: "Browse solutions", path: @helpers.workspace_solutions_path, icon: "layout-grid" }
      end
      actions.first(4)
    end

    def teacher_quick_actions
      actions = []
      if @gate.allow?("teaching.assignments.read")
        actions << { label: "My classes", path: @helpers.workspace_teaching_classes_path, icon: "presentation" }
        actions << { label: "My subjects", path: @helpers.workspace_teaching_subjects_path, icon: "book-open" }
      end
      if @gate.allow?("teaching.roster.read")
        actions << { label: "My students", path: @helpers.workspace_teaching_students_path, icon: "graduation-cap" }
      end
      if @gate.allow?("teaching.profile.manage")
        actions << { label: "My profile", path: @helpers.workspace_teaching_profile_path, icon: "user" }
      end
      actions.first(4)
    end

    def teacher_stats
      return [] unless @school

      scope = ::Teaching::AssignmentScope.new(user: @user, school: @school, academic_year: current_academic_year)

      [
        StatItem.new("My classes", scope.class_sections.count, scope.academic_year&.name || "No academic year", "presentation", "violet", @helpers.workspace_teaching_classes_path),
        StatItem.new("My subjects", scope.subjects.count, "From teaching assignments", "book-open", "blue", @helpers.workspace_teaching_subjects_path),
        StatItem.new("My students", scope.students.count, "Assigned class rosters only", "graduation-cap", "teal", @helpers.workspace_teaching_students_path)
      ]
    end


    private

    def present_activity(event)
      title = ACTIVITY_LABELS[event.action] || event.action.to_s.tr(".", " ").humanize
      actor = event.actor&.display_name
      resource_label = event.resource_type.present? ? event.resource_type.to_s.underscore.humanize : nil
      meta_parts = []
      meta_parts << actor if actor.present?
      meta_parts << resource_label if resource_label.present?
      meta_parts << event.occurred_at&.strftime("%d %b %Y · %H:%M")
      ActivityItem.new(
        title,
        meta_parts.compact.join(" · "),
        ACTIVITY_ICONS[event.action] || "activity",
        event.occurred_at
      )
    end

    def visible_schools
      if @membership.scope_type == "organisation"
        @organisation.schools.where(status: "active")
      elsif @school
        School.where(id: @school.id)
      else
        School.none
      end
    end

    def scope_filter
      if @membership.scope_type == "organisation"
        { organisation_id: @organisation.id }
      else
        { organisation_id: @organisation.id, school_id: @school&.id }
      end
    end

    def school_profile_complete?
      return false if @school.blank?

      @school.contact_email.present? || @school.contact_phone_e164.present? || @school.logo_institutional_file_id.present?
    end

    def student_like_maturity_signals
      signals = []
      signals << student_count if @gate.allow?("people.students.manage")
      signals << staff_count if @gate.allow?("people.staff.manage")
      signals << class_count if @gate.allow?("academics.structure.manage")
      signals << (active_team_count - 1) if @gate.allow?("people.memberships.read")
      signals << pending_invitation_count if @gate.allow?("invitations.sms.manage")
      signals.sum
    end

    def school_stats
      items = []
      if @gate.allow?("people.students.manage")
        count = scoped_active_students.count
        items << StatItem.new(
          "Students",
          count,
          count.positive? ? "Active directory records" : "Register your first student",
          "graduation-cap",
          "violet",
          @helpers.workspace_students_path
        )
      end
      if @gate.allow?("people.staff.manage")
        count = resource_scope.relation(StaffMember).where(employment_status: "active").count
        items << StatItem.new(
          "Teachers & staff",
          count,
          count.positive? ? "Institutional staff records" : "Add teachers or staff",
          "users-round",
          "blue",
          @helpers.workspace_staff_members_path
        )
      end
      if @gate.allow?("academics.structure.manage")
        count = class_count
        items << StatItem.new(
          "Classes",
          count,
          current_academic_year ? "In #{current_academic_year.name}" : "Create an academic year first",
          "presentation",
          "teal",
          @helpers.workspace_class_sections_path
        )
      end
      if @gate.allow?("campuses.manage")
        count = campus_count
        items << StatItem.new(
          "Campuses",
          count,
          count.positive? ? "Active sites" : "Add your first campus",
          "map-pinned",
          "amber",
          @helpers.workspace_campuses_path
        )
      end
      items
    end

    def organisation_stats
      items = []
      if @gate.allow?("school.settings.manage")
        count = visible_schools.count
        items << StatItem.new("Schools", count, "Active in your organisation", "school", "violet", @helpers.workspace_schools_path)
      end
      if @gate.allow?("people.memberships.read")
        count = active_team_count
        items << StatItem.new("Team members", count, "Active people", "users-round", "blue", @helpers.workspace_team_path)
      end
      if @gate.allow?("billing.subscription.read")
        count = active_solution_count
        items << StatItem.new("Active solutions", count, "Entitled modules", "layout-grid", "amber", @helpers.workspace_solutions_path)
      end
      if @gate.allow?("invitations.sms.manage")
        count = pending_invitation_count
        items << StatItem.new("Pending invitations", count, "Open invitations", "send", "teal", @helpers.workspace_invitations_path)
      end
      items
    end

    def recent_activity_scope
      scope = AuditEvent.includes(:actor).where(organisation_id: @organisation.id)
      scope = scope.where(school_id: [ nil, @school.id ]) if @school
      scope.order(occurred_at: :desc)
    end

    def resource_scope
      @resource_scope ||= Authorization::ResourceScope.new(
        membership: @membership,
        organisation: @organisation,
        school: @school,
        campus: @campus
      )
    end

    def scoped_active_students
      resource_scope.relation(Student).where(status: "active")
    end
  end
end

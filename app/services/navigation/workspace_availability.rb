# frozen_string_literal: true

module Navigation
  # Decides whether a registered workspace may appear as an operational switcher
  # destination for the current identity. Preserves commercial / implementation /
  # entitlement / authorization distinctions — never treats purchase as permission.
  class WorkspaceAvailability
    SwitcherEntry = Data.define(:workspace, :href, :available, :group)

    def initialize(actor:, membership:, organisation:, school:, gate:, helpers:)
      @actor = actor
      @membership = membership
      @organisation = organisation
      @school = school
      @gate = gate
      @helpers = helpers
    end

    def current(path)
      WorkspaceCatalogue.resolve_from_path(path)
    end

    def accessible?(workspace)
      return true if workspace.core?
      return false unless operational_workspace?(workspace)

      case workspace.id
      when "finance"
        finance_visible?
      when "timetable"
        timetable_visible?
      else
        false
      end
    end

    def switcher_entries
      entries = []
      entries << entry_for(WorkspaceCatalogue.core, group: "core")

      WorkspaceCatalogue.solutions.each do |workspace|
        next unless accessible?(workspace)

        entries << entry_for(workspace, group: "solutions")
      end

      if @gate.allow?("billing.subscription.read")
        entries << SwitcherEntry.new(
          workspace: WorkspaceDefinition.new(
            id: "explore_solutions",
            name: "Explore solutions",
            icon: "layout-grid",
            kind: :discovery,
            path_prefixes: [].freeze,
            solution_key: nil,
            entry_helper: :workspace_solutions_path
          ),
          href: @helpers.workspace_solutions_path,
          available: true,
          group: "discovery"
        )
      end

      if @gate.allow?("billing.invoices.read") || @gate.allow?("billing.subscription.manage")
        entries << SwitcherEntry.new(
          workspace: WorkspaceDefinition.new(
            id: "manage_subscriptions",
            name: "Manage subscriptions",
            icon: "file-text",
            kind: :discovery,
            path_prefixes: [].freeze,
            solution_key: nil,
            entry_helper: :workspace_billing_invoices_path
          ),
          href: @helpers.workspace_billing_invoices_path,
          available: true,
          group: "discovery"
        )
      end

      entries
    end

    private

    def entry_for(workspace, group:)
      SwitcherEntry.new(
        workspace: workspace,
        href: workspace.entry_path(@helpers),
        available: true,
        group: group
      )
    end

    def operational_workspace?(workspace)
      return true if workspace.core?
      return false if workspace.solution_key.blank?
      return true if workspace.id == "finance" # ED2-08A operational surface
      return true if workspace.id == "timetable" # configuration workspace exists

      Solutions::Catalogue.implemented?(workspace.solution_key)
    rescue StandardError
      false
    end

    def finance_visible?
      return false if @school.blank? || @membership.blank? || @actor.blank?

      Finance::Access.new(actor: @actor, membership: @membership, school: @school).visible?
    end

    def timetable_visible?
      return false if @school.blank?
      return false unless Timetable::Access.configuration_accessible?(organisation: @organisation, school: @school)
      return true if @gate.allow?("timetable.configure")

      @gate.allow?("timetable.read")
    end
  end
end

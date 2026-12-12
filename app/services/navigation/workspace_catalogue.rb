# frozen_string_literal: true

module Navigation
  # Extensible registry of Core and commercial solution workspaces.
  # Register future solutions here — do not scatter workspace metadata in views.
  module WorkspaceCatalogue
    module_function

    CORE = WorkspaceDefinition.new(
      id: "core",
      name: "Core",
      icon: "layout-dashboard",
      kind: :core,
      path_prefixes: ["/workspace"].freeze,
      solution_key: nil,
      entry_helper: :workspace_path
    ).freeze

    FINANCE = WorkspaceDefinition.new(
      id: "finance",
      name: "Finance",
      icon: "wallet",
      kind: :solution,
      path_prefixes: ["/workspace/finance"].freeze,
      solution_key: "finance",
      entry_helper: :workspace_finance_root_path
    ).freeze

    TIMETABLE = WorkspaceDefinition.new(
      id: "timetable",
      name: "Timetable",
      icon: "calendar",
      kind: :solution,
      path_prefixes: ["/workspace/timetable"].freeze,
      solution_key: "timetable",
      entry_helper: :workspace_timetable_root_path
    ).freeze

    # Most-specific solution matchers first; Core is the fallback.
    SOLUTIONS = [ FINANCE, TIMETABLE ].freeze
    ALL = ([ CORE ] + SOLUTIONS).freeze

    def find(id)
      ALL.find { |workspace| workspace.id == id.to_s }
    end

    def resolve_from_path(path)
      SOLUTIONS.find { |workspace| workspace.matches_path?(path) } || CORE
    end

    def core
      CORE
    end

    def solutions
      SOLUTIONS
    end

    # Instructions for future solutions:
    # 1. Add a WorkspaceDefinition constant with stable id, icon, prefixes and entry helper.
    # 2. Append it to SOLUTIONS (most-specific prefixes before overlapping ones).
    # 3. Add Navigation::Registry catalogue + visibility for that workspace id.
    # 4. Keep unfinished modules out of SOLUTIONS until an operational workspace exists.
  end
end

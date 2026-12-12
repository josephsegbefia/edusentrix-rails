# frozen_string_literal: true

module Navigation
  # Immutable metadata for a registered application workspace.
  # Navigation items live in Navigation::Registry; this definition drives
  # route ownership, the workspace switcher and availability checks.
  WorkspaceDefinition = Data.define(
    :id,
    :name,
    :icon,
    :kind,
    :path_prefixes,
    :solution_key,
    :entry_helper
  ) do
    def core?
      kind == :core
    end

    def solution?
      kind == :solution
    end

    def matches_path?(path)
      normalized = path.to_s.split("?", 2).first
      path_prefixes.any? do |prefix|
        normalized == prefix || normalized.start_with?("#{prefix}/")
      end
    end

    def entry_path(helpers)
      helpers.public_send(entry_helper)
    end
  end
end

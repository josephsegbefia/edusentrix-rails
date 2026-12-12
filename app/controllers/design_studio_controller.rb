# frozen_string_literal: true

class DesignStudioController < ApplicationController
  layout "design_studio"

  before_action :ensure_design_studio_enabled!

  SECTIONS = [
    { id: "overview", label: "Overview", icon: "home" },
    { id: "foundations", label: "Foundations", icon: "palette" },
    { id: "typography", label: "Typography", icon: "type" },
    { id: "icons", label: "Icons", icon: "sparkles" },
    { id: "components", label: "Components", icon: "box" },
    { id: "selection", label: "Selection", icon: "list" },
    { id: "datetime", label: "Date & time", icon: "calendar" },
    { id: "overlays", label: "Overlays", icon: "layers" },
    { id: "tables", label: "Data tables", icon: "table" },
    { id: "specialized", label: "Specialized", icon: "sparkles" },
    { id: "uploaders", label: "Uploaders", icon: "upload" },
    { id: "compositions", label: "Compositions", icon: "layout" },
    { id: "workspaces", label: "Workspaces", icon: "panel-left" },
    { id: "playground", label: "Playground", icon: "layout" },
    { id: "coming-soon", label: "Later slices", icon: "settings" }
  ].freeze

  # Explicit allowlist — never interpolate raw params into render paths.
  SECTION_PARTIALS = {
    "overview" => "design_studio/sections/overview",
    "foundations" => "design_studio/sections/foundations",
    "typography" => "design_studio/sections/typography",
    "icons" => "design_studio/sections/icons",
    "components" => "design_studio/sections/components",
    "selection" => "design_studio/sections/selection",
    "datetime" => "design_studio/sections/datetime",
    "overlays" => "design_studio/sections/overlays",
    "tables" => "design_studio/sections/tables",
    "specialized" => "design_studio/sections/specialized",
    "uploaders" => "design_studio/sections/uploaders",
    "compositions" => "design_studio/sections/compositions",
    "workspaces" => "design_studio/sections/workspaces",
    "playground" => "design_studio/sections/playground",
    "coming-soon" => "design_studio/sections/coming_soon"
  }.freeze

  def show
    requested = params[:section].to_s
    @section = SECTION_PARTIALS.key?(requested) ? requested : "overview"
    @section_partial = SECTION_PARTIALS.fetch(@section)
    @nav = SECTIONS
  end

  private

  def ensure_design_studio_enabled!
    return if DesignStudio.enabled?

    head :not_found
  end
end

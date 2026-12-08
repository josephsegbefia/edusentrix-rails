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
    { id: "playground", label: "Playground", icon: "layout" },
    { id: "coming-soon", label: "Later slices", icon: "settings" }
  ].freeze

  def show
    @section = params[:section].presence || "overview"
    @section = "overview" unless SECTIONS.any? { |s| s[:id] == @section }
    @nav = SECTIONS
  end

  private

  def ensure_design_studio_enabled!
    return if DesignStudio.enabled?

    head :not_found
  end
end

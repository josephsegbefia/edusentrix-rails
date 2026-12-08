# frozen_string_literal: true

module DesignStudio
  class BaseController < ApplicationController
    layout "design_studio"

    before_action :ensure_design_studio_enabled!

    private

    def ensure_design_studio_enabled!
      return if DesignStudio.enabled?

      head :not_found
    end
  end
end
# frozen_string_literal: true

module Family
  class BaseController < ApplicationController
    layout "family"

    before_action :require_authentication!
    before_action :load_access_policy!
    before_action :require_family_access!

    helper_method :family_access

    private

    def load_access_policy!
      @family_access = Family::AccessPolicy.new(user: current_user)
    end

    def family_access
      @family_access
    end

    def require_family_access!
      return if family_access.can_access_portal?

      # Fail closed — show restricted foundation rather than institutional workspace.
      render "family/home/restricted", status: :forbidden and return if action_name == "show" && controller_name == "home"

      redirect_to family_root_path and return
    end

    def set_page!(title:)
      @page_title = title
    end
  end
end

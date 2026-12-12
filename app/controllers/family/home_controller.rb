# frozen_string_literal: true

module Family
  class HomeController < BaseController
    skip_before_action :require_family_access!, only: :show

    def show
      set_page!(title: "Family")
      @disposition = family_access.disposition
      @students = family_access.can_access_portal? ? family_access.students : Student.none
      @memberships = eligible_memberships_for(current_user)
    end
  end
end

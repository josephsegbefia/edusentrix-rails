# frozen_string_literal: true

module Workspace
  module Teaching
    class ProfilesController < Workspace::BaseController
      def show
        return unless authorize_workspace!("teaching.profile.manage")

        set_page!(title: "My profile", breadcrumbs: [
          { label: "Home", path: workspace_path },
          { label: "My profile" }
        ])
        @staff = current_school && StaffMember.find_by(user_id: current_user.id, school_id: current_school.id)
      end

      def update
        return unless authorize_workspace!("teaching.profile.manage")

        # Teachers may update personal display preferences only — never employment, roles, campus, or login destination.
        if current_user.update(display_name: profile_params[:display_name].to_s.strip.presence || current_user.display_name)
          redirect_to workspace_teaching_profile_path, notice: "Profile updated."
        else
          @staff = current_school && StaffMember.find_by(user_id: current_user.id, school_id: current_school.id)
          set_page!(title: "My profile", breadcrumbs: [ { label: "Home", path: workspace_path }, { label: "My profile" } ])
          render :show, status: :unprocessable_entity
        end
      end

      private

      def profile_params
        params.require(:user).permit(:display_name)
      end
    end
  end
end

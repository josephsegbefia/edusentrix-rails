# frozen_string_literal: true

class WorkspaceController < Workspace::BaseController
  def show
    set_page!(title: "Home", breadcrumbs: [])
    @dashboard = Workspace::DashboardPresenter.new(
      user: current_user,
      membership: current_membership,
      organisation: current_organisation,
      school: current_school,
      campus: current_campus,
      gate: workspace_gate,
      helpers: self
    )
    @activity_page = params.fetch(:activity_page, 1).to_i
    @recent_activity_total = @dashboard.recent_activity_total_count
    @recent_activity = @dashboard.recent_activity(page: @activity_page)
  end
end

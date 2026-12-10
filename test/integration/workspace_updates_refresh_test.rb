# frozen_string_literal: true

require "test_helper"

class WorkspaceUpdatesRefreshTest < ActionDispatch::IntegrationTest
  setup do
    @graph = build_org_graph!
    @owner = create_user!(name: "Updates Owner", phone: "+233200099851", email: "updates.owner@example.test", phone_verified_at: Time.current)
    @membership = create_membership!(user: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: @owner, membership: @membership)
    cookies[Auth::SessionManager::COOKIE_NAME] = session.raw_token
  end

  test "notification search status and category pagination preserve recipient scope" do
    21.times { |index| note!(title: "Admissions #{index}", category: "admissions") }
    note!(title: "Read only", category: "system", read_at: Time.current)
    other = create_user!(name: "Other Recipient", phone: "+233200099852")
    note!(recipient: other, title: "Private other recipient")
    note!(organisation: @graph[:org_b], school: @graph[:school_b1], title: "Private other organisation")
    get workspace_notifications_path(tab: "unread", category: "admissions", q: "Admissions", page: 999)
    assert_response :success
    assert_select ".es-notification", count: 1
    assert_select '.es-pagination a[href*="category=admissions"][href*="q=Admissions"][href*="tab=unread"]'
    assert_no_match(/Private other/, response.body)
  end

  test "mark read preserves filters and clamps the now smaller unread page" do
    note = note!(category: "admissions")
    post mark_read_workspace_notification_path(note), params: { tab: "unread", category: "admissions", page: 999 }
    assert note.reload.read?
    assert_redirected_to workspace_notifications_path(tab: "unread", category: "admissions", page: 1, filters: "1")
    follow_redirect!
    assert_select "h3", text: "No updates match this view"
  end

  test "mark all read leaves other recipients and other organisations unchanged" do
    own = note!
    global = note!(organisation: nil, school: nil)
    outside = note!(organisation: @graph[:org_b], school: @graph[:school_b1])
    other = create_user!(name: "Other Recipient", phone: "+233200099853")
    private_note = note!(recipient: other)
    post mark_all_read_workspace_notifications_path
    assert_redirected_to workspace_notifications_path
    assert own.reload.read?
    assert global.reload.read?
    refute outside.reload.read?
    refute private_note.reload.read?
  end

  test "individual mark read rejects notifications outside the current context" do
    note = note!(organisation: @graph[:org_b], school: @graph[:school_b1])
    post mark_read_workspace_notification_path(note)
    assert_redirected_to workspace_notifications_path
    refute note.reload.read?
  end

  test "topbar badges match current organisation and account menu has real sign out form" do
    note!
    note!(organisation: @graph[:org_b], school: @graph[:school_b1])
    task!
    task!(organisation: @graph[:org_b], school: @graph[:school_b1])
    get workspace_notifications_path
    assert_response :success
    assert_select '.es-app-topbar a[aria-label="Notifications, 1 unread"]'
    assert_select '.es-app-topbar a[aria-label="Task centre, 1 open"]'
    assert_select "#workspace-account-menu .es-account-menu__identity", text: /updates.owner@example.test/
    assert_select '#workspace-account-menu form[action=?] input[name="_method"][value="delete"]', sign_out_path
    assert_select '#workspace-account-trigger[aria-haspopup="menu"][aria-expanded="false"]'
  end

  test "task directory clamps pages and retains queue search filters" do
    25.times { |index| task!(task_type: "roster.import.#{index}") }
    task!(queue_name: "reports", task_type: "report.build")
    outsider = create_user!(name: "Other Actor", phone: "+233200099854")
    hidden = task!(actor: outsider, task_type: "private.other")
    get workspace_tasks_path(queue_name: "default", q: "roster", page: 999)
    assert_response :success
    assert_select ".es-task-card", count: 1
    assert_select '.es-pagination a[href*="queue_name=default"][href*="q=roster"]'
    get workspace_task_path(hidden)
    assert_redirected_to workspace_tasks_path
  end

  test "measurable zero progress is visible and unmeasurable work gets no invented percentage" do
    measured = task!(task_type: "students.import", status: "running", progress_measurable: true, progress_percent: 0, progress_stage: "Reading records")
    unmeasured = task!(task_type: "reports.prepare", status: "running", progress_stage: "Preparing reports")
    get workspace_tasks_path
    assert_response :success
    assert_select '[role="progressbar"][aria-valuenow="0"]', count: 1
    get workspace_task_path(measured)
    assert_select '[role="progressbar"][aria-valuenow="0"]'
    get workspace_task_path(unmeasured)
    assert_select '[role="progressbar"]', count: 0
    assert_match(/Progress is reported by stage/, response.body)
  end

  test "failed task detail escapes errors and preserves real result data" do
    task = task!(status: "failed", error_message: "Could not read <script>alert(1)</script>", result_payload: { processed: 3, rejected: 1 })
    get workspace_task_path(task)
    assert_response :success
    assert_select ".es-task-error script", count: 0
    assert_select ".es-task-error p", text: /Could not read <script>/
    assert_select ".es-task-result pre", text: /processed/
  end

  test "completed task without timing metadata does not imply unfinished work" do
    task = task!(status: "completed")
    get workspace_task_path(task)
    assert_response :success
    assert_match(/Time not recorded/, response.body)
    assert_no_match(/Not finished|Not started/, response.body)
  end

  private

  def note!(**attrs)
    Notification.create!({ recipient: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], category: "system", title: "New school update", body: "Review the latest school activity." }.merge(attrs))
  end

  def task!(**attrs)
    BackgroundTask.create!({ actor: @owner, organisation: @graph[:org_a], school: @graph[:school_a1], task_type: "roster.import", queue_name: "default", status: "queued", queued_at: Time.current }.merge(attrs))
  end
end

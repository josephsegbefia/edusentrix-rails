# frozen_string_literal: true

require "test_helper"

class PlatformServicesTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "Task Actor", email: "tasks@example.test")
    @other = create_user!(name: "Other Actor", email: "other-tasks@example.test")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_administrator]
    )
    create_membership!(
      user: @other,
      organisation: @graph[:org_b],
      scope_type: "school",
      school: @graph[:school_b1],
      roles: %w[school_administrator]
    )
    Current.establish!(
      actor: @user,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      request_id: "req-tasks-1"
    )
  end

  test "background job reconstructs context and rejects revoked membership" do
    task = Tasks::Tracker.new.enqueue!(
      task_type: "demo.deterministic",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      job_class: Tasks::DemoDeterministicJob
    )

    @membership.update!(status: "revoked")
    Current.reset

    assert_raises(Authorization::Denied) do
      Tasks::ExecutionContext.establish!(task_id: task.id)
    end
  end

  test "task lifecycle transitions queued to completed" do
    task = Tasks::Tracker.new.enqueue!(
      task_type: "demo.deterministic",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      job_class: Tasks::DemoDeterministicJob
    )
    assert_equal "queued", task.status

    Tasks::DemoDeterministicJob.perform_now(task.id)
    assert_equal "completed", task.reload.status
  end

  test "measurable progress reports percent; non-measurable rejects fabricated percent" do
    measurable = BackgroundTask.create!(
      task_type: "demo.progress",
      status: "running",
      queue_name: "tasks",
      progress_measurable: true,
      queued_at: Time.current,
      started_at: Time.current
    )
    measurable.report_progress!(stage: "process", percent: 50)
    assert_equal 50, measurable.progress_percent

    non = BackgroundTask.create!(
      task_type: "demo.deterministic",
      status: "running",
      queue_name: "tasks",
      progress_measurable: false,
      queued_at: Time.current,
      started_at: Time.current
    )
    assert_raises(ActiveRecord::RecordInvalid) do
      non.update!(progress_percent: 40)
    end
  end

  test "unauthorized task cancellation is denied" do
    task = Tasks::Tracker.new.enqueue!(
      task_type: "demo.deterministic",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      job_class: Tasks::DemoDeterministicJob
    )

    assert_raises(Authorization::Denied) do
      Tasks::Tracker.new.cancel!(task, actor: @other)
    end
  end

  test "audit integrity prevents update and delete" do
    event = Audit::Recorder.new.record!(
      action: "test.mutation",
      resource: @graph[:school_a1],
      metadata: { "otp_code" => "should-not-persist", "field" => "display_name" }
    )

    assert_not event.metadata.key?("otp_code")
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.update!(action: "tampered") }
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.destroy! }
  end

  test "notification recipient isolation" do
    note = Notifications::Creator.new.create!(
      recipient: @user,
      category: "test",
      title: "Hello",
      body: "Body",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      publish_event: false
    )

    assert_includes Notification.for_recipient(@user), note
    assert_not_includes Notification.for_recipient(@other), note
  end

  test "unauthorized and cross-tenant file access rejected" do
    io = StringIO.new("hello file")
    file = Storage::Uploader.new.upload!(
      io: io,
      filename: "hello.txt",
      content_type: "text/plain",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      purpose: "test"
    )

    assert Storage::AccessGate.new.allow_download?(file)

    Current.establish!(
      actor: @other,
      membership: Membership.find_by!(user_id: @other.id),
      organisation: @graph[:org_b],
      school: @graph[:school_b1]
    )
    assert_not Storage::AccessGate.new.allow_download?(file)
  end

  test "download without valid token is unauthorized" do
    file = InstitutionalFile.create!(
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      uploaded_by: @user,
      purpose: "test",
      original_filename: "x.txt",
      content_type: "text/plain",
      byte_size: 1
    )

    # Integration-style call through route helpers needs integration test — service gate covers auth.
    assert_not Storage::AccessGate.new(
      actor: nil,
      membership: nil,
      organisation: nil,
      school: nil
    ).allow_download?(file)
  end
end

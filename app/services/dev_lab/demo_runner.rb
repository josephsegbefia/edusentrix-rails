# frozen_string_literal: true

module DevLab
  # Allowlisted Dev Lab demonstrations only — no arbitrary job execution.
  class DemoRunner
    def initialize(action_key)
      raise SecurityError, "Dev Lab disabled" unless DevLab.enabled?
      @action_key = action_key
    end

    def run!
      send(@action_key)
    end

    private

    def demo_admin_context!
      user = User.find_by!(demo_key: "demo_school_admin")
      membership = Membership.find_by!(demo_key: "m_school_admin")
      school = membership.school || School.find_by!(demo_key: "sunrise_academy")
      organisation = membership.organisation
      entitle_core!(organisation, school)
      Current.establish!(actor: user, membership: membership, organisation: organisation, school: school)
      [ user, membership, organisation, school ]
    end

    def entitle_core!(organisation, school)
      # Core permissions do not require solution entitlements.
      organisation
      school
    end

    def create_event
      _user, _membership, organisation, school = demo_admin_context!
      event = nil
      ActiveRecord::Base.transaction do
        event = Events::OutboxPublisher.new.publish!(
          event_type: "platform.demo.ping",
          organisation: organisation,
          school: school,
          actor: Current.actor,
          payload: { "source" => "dev_lab", "note" => "durable demo event" }
        )
      end
      "Created outbox event #{event.event_id} (pending)"
    end

    def process_job
      user, _membership, organisation, school = demo_admin_context!
      task = Tasks::Tracker.new.enqueue!(
        task_type: "demo.deterministic",
        queue_name: "tasks",
        organisation: organisation,
        school: school,
        actor: user,
        input_payload: { "demo" => true },
        job_class: Tasks::DemoDeterministicJob
      )
      Tasks::DemoDeterministicJob.perform_now(task.id)
      Events::DispatchOutboxJob.perform_now
      "Processed demo job for task #{task.id} (status=#{task.reload.status})"
    end

    def report_task_progress
      user, _membership, organisation, school = demo_admin_context!
      task = Tasks::Tracker.new.enqueue!(
        task_type: "demo.progress",
        queue_name: "tasks",
        organisation: organisation,
        school: school,
        actor: user,
        progress_measurable: true,
        input_payload: { "demo" => "progress" },
        job_class: Tasks::DemoProgressJob
      )
      Tasks::DemoProgressJob.perform_now(task.id)
      "Progress demo task #{task.id} → #{task.reload.progress_percent}% (#{task.progress_stage})"
    end

    def simulate_job_failure
      user, _membership, organisation, school = demo_admin_context!
      task = Tasks::Tracker.new.enqueue!(
        task_type: "demo.failure",
        queue_name: "tasks",
        organisation: organisation,
        school: school,
        actor: user,
        input_payload: { "demo" => "failure" },
        job_class: Tasks::DemoFailureJob
      )
      Tasks::DemoFailureJob.perform_now(task.id)
      "Simulated failure for task #{task.id} (status=#{task.reload.status})"
    end

    def create_audit
      _user, _membership, organisation, school = demo_admin_context!
      event = Audit::Recorder.new.record!(
        action: "dev_lab.demo.audit",
        resource: school,
        organisation: organisation,
        school: school,
        metadata: { "source" => "dev_lab" }
      )
      "Created audit event #{event.id}"
    end

    def create_notification
      user, _membership, organisation, school = demo_admin_context!
      notification = Notifications::Creator.new.create!(
        recipient: user,
        category: "dev_lab.demo",
        title: "Dev Lab notification",
        body: "Fictional in-app notification for infrastructure verification.",
        organisation: organisation,
        school: school,
        resource: school
      )
      Events::DispatchOutboxJob.perform_now
      "Created notification #{notification.id} for #{user.display_name}"
    end

    def validate_file_access
      user, membership, organisation, school = demo_admin_context!
      io = StringIO.new("dev-lab demo file #{Time.current.iso8601}")
      file = Storage::Uploader.new.upload!(
        io: io,
        filename: "dev-lab-demo.txt",
        content_type: "text/plain",
        organisation: organisation,
        school: school,
        purpose: "dev_lab_demo",
        uploaded_by: user
      )
      token = Storage::DownloadToken.issue(
        file: file,
        user: user,
        membership: membership,
        organisation: organisation,
        school: school
      )
      path = Rails.application.routes.url_helpers.institutional_file_path(file, token: token)
      "Uploaded institutional file #{file.id}. Authorized local path: #{path}"
    end

    def test_realtime
      user, membership, organisation, school = demo_admin_context!
      event = nil
      ActiveRecord::Base.transaction do
        event = Events::OutboxPublisher.new.publish!(
          event_type: "platform.demo.ping",
          organisation: organisation,
          school: school,
          actor: user,
          payload: { "source" => "dev_lab_realtime" }
        )
      end
      Events::Dispatcher.new.dispatch_one!(event)
      cable_token = Cable::DevToken.issue(user: user, membership: membership)
      "Dispatched event #{event.event_id}. Dev cable token issued (15m). school_id=#{school.id} token_prefix=#{cable_token[0, 12]}…"
    end
  end
end

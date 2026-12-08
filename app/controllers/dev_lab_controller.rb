# frozen_string_literal: true

class DevLabController < ApplicationController
  layout "dev_lab"

  before_action :ensure_dev_lab_enabled!
  before_action :ensure_local_dev_lab_request!

  SECTIONS = [
    { id: "overview", label: "Overview" },
    { id: "institutions", label: "Institutions" },
    { id: "personas", label: "Personas" },
    { id: "permissions", label: "Permissions" },
    { id: "events", label: "Events / outbox" },
    { id: "jobs", label: "Background jobs" },
    { id: "tasks", label: "Task progress" },
    { id: "audit", label: "Audit history" },
    { id: "notifications", label: "Notifications" },
    { id: "storage", label: "Local storage" },
    { id: "diagnostics", label: "System health" },
    { id: "deliveries", label: "OTP / invitations" },
    { id: "roadmap", label: "Progressive roadmap" }
  ].freeze

  SECTION_PARTIALS = {
    "overview" => "dev_lab/sections/overview",
    "institutions" => "dev_lab/sections/institutions",
    "personas" => "dev_lab/sections/personas",
    "permissions" => "dev_lab/sections/permissions",
    "events" => "dev_lab/sections/events",
    "jobs" => "dev_lab/sections/jobs",
    "tasks" => "dev_lab/sections/tasks",
    "audit" => "dev_lab/sections/audit",
    "notifications" => "dev_lab/sections/notifications",
    "storage" => "dev_lab/sections/storage",
    "diagnostics" => "dev_lab/sections/diagnostics",
    "deliveries" => "dev_lab/sections/deliveries",
    "roadmap" => "dev_lab/sections/roadmap"
  }.freeze

  DEMO_ACTIONS = %w[
    create_event
    process_job
    report_task_progress
    simulate_job_failure
    create_audit
    create_notification
    validate_file_access
    test_realtime
  ].freeze

  def show
    requested = params[:section].to_s
    @section = SECTION_PARTIALS.key?(requested) ? requested : "overview"
    @section_partial = SECTION_PARTIALS.fetch(@section)
    @nav = SECTIONS
    load_demo_catalogue!
    load_platform_diagnostics!
  end

  def demo
    action_key = params[:demo_action].to_s
    unless DEMO_ACTIONS.include?(action_key)
      redirect_to dev_lab_section_path("diagnostics"), alert: "Unknown demo action"
      return
    end

    message = DevLab::DemoRunner.new(action_key).run!
    redirect_back fallback_location: dev_lab_path, notice: message
  rescue StandardError => e
    redirect_back fallback_location: dev_lab_path, alert: "Demo failed: #{e.class}: #{e.message}"
  ensure
    Current.reset
  end

  private

  def load_demo_catalogue!
    @demo_organisations = Organisation.where.not(demo_key: nil).order(:display_name)
    @demo_schools = School.where.not(demo_key: nil).includes(:organisation).order(:display_name)
    @demo_users = User.where.not(demo_key: nil).order(:display_name)
    @demo_memberships = Membership.where.not(demo_key: nil).includes(:user, :organisation, :school, :role_assignments).order(:demo_key)
  end

  def load_platform_diagnostics!
    @outbox_events = OutboxEvent.order(created_at: :desc).limit(25)
    @background_tasks = BackgroundTask.order(created_at: :desc).limit(25)
    @audit_events = AuditEvent.order(occurred_at: :desc).limit(25)
    @notifications = Notification.order(created_at: :desc).limit(25)
    @institutional_files = InstitutionalFile.order(created_at: :desc).limit(25)
    @communication_deliveries = CommunicationDelivery.order(created_at: :desc).limit(40)
    @otp_challenges = OtpChallenge.order(created_at: :desc).limit(25)
    @solid_queue_ready = solid_queue_count("solid_queue_ready_executions")
    @solid_queue_failed = solid_queue_count("solid_queue_failed_executions")
    @solid_queue_jobs = solid_queue_count("solid_queue_jobs")
  end

  SOLID_QUEUE_COUNT_TABLES = {
    "solid_queue_ready_executions" => "solid_queue_ready_executions",
    "solid_queue_failed_executions" => "solid_queue_failed_executions",
    "solid_queue_jobs" => "solid_queue_jobs"
  }.freeze

  def solid_queue_count(table)
    safe_table = SOLID_QUEUE_COUNT_TABLES[table]
    return "n/a" unless safe_table
    return "n/a" unless ActiveRecord::Base.connection.data_source_exists?(safe_table)

    ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM #{safe_table}")
  rescue StandardError
    "error"
  end


  def ensure_dev_lab_enabled!
    return if DevLab.enabled?

    head :not_found
  end

  def ensure_local_dev_lab_request!
    return if request.local?

    head :forbidden
  end
end

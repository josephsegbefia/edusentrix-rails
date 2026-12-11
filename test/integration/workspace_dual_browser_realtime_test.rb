# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

# AUD-14 residual: actual dual-browser Action Cable delivery (not mocked broadcasts only).
class WorkspaceDualBrowserRealtimeTest < ActiveSupport::TestCase
  self.use_transactional_tests = true

  test "authorized second browser receives institution invalidation after outbox dispatch" do
    previous_cable = ActionCable.server.config.cable.deep_dup
    ActionCable.server.config.cable = { "adapter" => "async" }

    graph = build_org_graph!
    school = graph[:school_a1]
    organisation = graph[:org_a]
    campus_main = graph[:campus_a1_main]
    campus_east = graph[:campus_a1_east]

    owner = create_user!(name: "Realtime Owner A", phone: "+233200099901", phone_verified_at: Time.current)
    viewer = create_user!(name: "Realtime Viewer B", phone: "+233200099902", phone_verified_at: Time.current)
    campus_user = create_user!(name: "Realtime Campus C", phone: "+233200099903", phone_verified_at: Time.current)

    owner_membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    viewer_membership = create_membership!(user: viewer, organisation: organisation, school: school, scope_type: "school", roles: %w[school_administrator])
    campus_membership = create_membership!(
      user: campus_user,
      organisation: organisation,
      school: school,
      campus: campus_main,
      scope_type: "campus",
      roles: %w[school_administrator]
    )

    owner_session = Auth::SessionManager.create_session!(user: owner, membership: owner_membership)
    viewer_session = Auth::SessionManager.create_session!(user: viewer, membership: viewer_membership)
    campus_session = Auth::SessionManager.create_session!(user: campus_user, membership: campus_membership)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    host = "http://#{server.host}:#{server.port}"
    output = Rails.root.join("docs/acceptance/ED2-04-H4/realtime")
    FileUtils.mkdir_p(output)

    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1280,900")

    driver_a = Selenium::WebDriver.for(:chrome, options: options)
    driver_b = Selenium::WebDriver.for(:chrome, options: options)
    driver_c = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 20)

    begin
      sign_in_browser(driver_a, host, owner_session.raw_token)
      sign_in_browser(driver_b, host, viewer_session.raw_token)
      sign_in_browser(driver_c, host, campus_session.raw_token)

      driver_b.navigate.to("#{host}/workspace/students")
      wait.until { driver_b.find_elements(css: "body[data-controller*='institution-sync']").any? }
      driver_b.execute_script(<<~JS)
        window.__ed2RealtimeEvents = [];
        const body = document.body;
        const original = body.dataset.institutionSyncProbeAttached;
        if (!original) {
          body.dataset.institutionSyncProbeAttached = "1";
          document.addEventListener("turbo:before-visit", () => window.__ed2RealtimeVisits = (window.__ed2RealtimeVisits || 0) + 1);
        }
      JS

      # Dirty form on viewer: incoming updates must show banner, not clobber edits.
      driver_b.navigate.to("#{host}/workspace")
      wait.until { driver_b.find_elements(css: "[data-institution-sync-target='banner']").any? }
      driver_b.execute_script(<<~JS)
        const form = document.createElement("form");
        form.id = "probe-dirty-form";
        const input = document.createElement("input");
        input.name = "probe";
        input.value = "dirty";
        input.defaultValue = "";
        form.appendChild(input);
        document.querySelector("main")?.appendChild(form);
      JS

      driver_c.navigate.to("#{host}/workspace")
      wait.until { driver_c.find_elements(css: "body[data-controller*='institution-sync']").any? }
      driver_c.execute_script("window.__ed2CampusBannerWasShown = false;")

      # Authorized mutation in owner context → outbox pending event.
      Current.establish!(actor: owner, membership: owner_membership, organisation: organisation, school: school, campus: campus_east)
      student = Student.create!(
        organisation: organisation,
        school: school,
        primary_campus: campus_east,
        given_name: "Realtime",
        family_name: "Learner",
        student_identifier: "RT-#{SecureRandom.hex(3)}",
        status: "active"
      )
      Events::OutboxPublisher.new.publish!(
        event_type: "institution.people.changed",
        organisation: organisation,
        school: school,
        campus: campus_east,
        actor: owner,
        resource: student,
        payload: { "action" => "students.create", "resource_type" => "Student", "resource_id" => student.id }
      )
      Current.reset

      delivered = Events::Dispatcher.new.dispatch_batch!
      assert delivered.any?, "outbox dispatcher must deliver at least one event"

      # Viewer with dirty form should see non-destructive banner.
      wait.until {
        banner = driver_b.find_elements(css: "[data-institution-sync-target='banner']").first
        banner && banner.displayed?
      }
      driver_b.save_screenshot(output.join("viewer-dirty-form-banner.png").to_s)
      assert_equal "dirty", driver_b.find_element(id: "probe-dirty-form").find_element(css: "input").attribute("value")

      # Clear dirty state and refresh; student directory should reconcile.
      driver_b.execute_script("document.getElementById('probe-dirty-form')?.remove();")
      driver_b.find_element(css: "[data-institution-sync-target='refreshButton']").click
      wait.until { driver_b.current_url.include?("/workspace") }

      driver_b.navigate.to("#{host}/workspace/students")
      wait.until { driver_b.find_element(css: "main").text.include?("Realtime") || driver_b.page_source.include?(student.student_identifier) }
      driver_b.save_screenshot(output.join("viewer-directory-after-refresh.png").to_s)

      # Campus-restricted user must ignore sibling-campus envelopes (banner stays hidden for east campus event).
      sleep 1.5
      campus_banner = driver_c.find_elements(css: "[data-institution-sync-target='banner']").first
      assert campus_banner
      assert_equal false, campus_banner.displayed?, "campus-scoped viewer must not surface sibling-campus invalidation banner"
      driver_c.save_screenshot(output.join("campus-viewer-no-sibling-banner.png").to_s)

      # Reconnect reconcile: set cursor behind and ask channel via controller path by toggling visibility.
      driver_b.execute_script("document.body.dataset.institutionSyncLastSeqValue = '0';")
      driver_b.execute_script("document.dispatchEvent(new Event('visibilitychange')); Object.defineProperty(document, 'visibilityState', {configurable:true, get:() => 'visible'}); document.dispatchEvent(new Event('visibilitychange'));")

      # Revoked membership cannot keep Cable identity for new connections.
      viewer_membership.update!(status: "revoked", revoked_at: Time.current)
      revoked = Selenium::WebDriver.for(:chrome, options: options)
      begin
        sign_in_browser(revoked, host, viewer_session.raw_token)
        revoked.navigate.to("#{host}/workspace")
        # Session should fail operable membership and redirect away from workspace shell.
        wait.until { !revoked.current_url.include?("/workspace") || revoked.find_elements(css: "body[data-controller*='institution-sync']").empty? }
        revoked.save_screenshot(output.join("revoked-membership-blocked.png").to_s)
      ensure
        revoked.quit
      end

      File.write(output.join("evidence.json"), JSON.pretty_generate({
        delivered_event_ids: delivered.map(&:event_id),
        student_id: student.id,
        campus_east_id: campus_east.id,
        campus_main_id: campus_main.id,
        screenshots: Dir[output.join("*.png")].map { |p| File.basename(p) }
      }))
    ensure
      driver_a&.quit
      driver_b&.quit
      driver_c&.quit
      ActionCable.server.config.cable = previous_cable
      Current.reset
    end
  end

  private

  def sign_in_browser(driver, host, raw_token)
    driver.navigate.to("#{host}/up")
    driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: raw_token, path: "/")
  end
end

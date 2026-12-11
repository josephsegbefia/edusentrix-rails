# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceCommunicationsBrowserTest < ActiveSupport::TestCase
  test "communications management renders empty history and channel readiness" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    owner = create_user!(name: "Comms Browser Owner", phone: "+233241008811", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)

    CommunicationDelivery.create!(
      channel: "sms",
      destination: "+233241008899",
      template_key: "invitation.issued",
      status: "simulated",
      category: Communications::Categories::PLATFORM_ESSENTIAL,
      operation_key: "auth.invitation.issue",
      source_solution: "core",
      organisation: organisation,
      school: school,
      provider: "test",
      metadata: { "note" => "recorded_not_external_success" }
    )

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("docs/acceptance/ED2-05")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")

      {
        desktop: [ 1440, 1000 ],
        tablet: [ 834, 1112 ],
        mobile: [ 390, 844 ]
      }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        driver.navigate.to("#{host}/workspace/communications")
        wait.until { driver.execute_script("return !!document.querySelector('.es-hero-card__title, main h1')") }
        body_text = driver.execute_script("return document.body.innerText")
        assert_includes body_text, "Communications"
        assert_includes body_text, "Available channels"
        assert_includes body_text, "WhatsApp"
        assert_includes body_text, "Recorded only"
        refute_includes body_text, "+233241008899"
        refute_includes body_text, "100% delivered"
        overflow = driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
        refute overflow, "#{viewport} layout overflowed"
        driver.save_screenshot(output.join("communications-#{viewport}.png").to_s)
      end
    ensure
      driver.quit
    end
  end
end

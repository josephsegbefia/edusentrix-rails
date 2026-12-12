# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSchoolWeekR2PreBrowserTest < ActiveSupport::TestCase
  test "clean school week empty state has new schedule and no resume draft" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    school.update!(display_name: "R2-PRE Clean School")
    owner = create_user!(name: "R2 Pre Owner", phone: "+233241009955", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    auth = Auth::SessionManager.create_session!(user: owner, membership: membership)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1440,1000")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 20)
    output = Rails.root.join("docs/acceptance/ED2-07S-R2-PRE/browser")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/school_week")
      wait.until { driver.find_element(css: "body").text.include?("School week") }
      body = driver.find_element(css: "body").text
      assert_includes body, "New schedule"
      refute_includes body, "Resume unfinished draft"
      refute_includes body, "Set up school week"
      driver.save_screenshot(output.join("01-clean-empty-state-1440.png").to_s)

      driver.manage.window.resize_to(390, 844)
      driver.navigate.to("#{host}/workspace/school_week")
      wait.until { driver.find_element(css: "body").text.include?("School week") }
      driver.save_screenshot(output.join("02-clean-empty-state-390.png").to_s)
    ensure
      driver.quit
    end
  end
end

# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class CommercialMarketplaceBrowserTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  test "marketplace billing empty states and platform commercial gate evidence" do
    graph = build_org_graph!
    owner = create_user!(name: "Commercial Browser", phone: "+233241006101", phone_verified_at: Time.current)
    membership = create_membership!(
      user: owner,
      organisation: graph[:org_a],
      scope_type: "school",
      school: graph[:school_a1],
      roles: %w[school_owner]
    )
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)

    output = Rails.root.join("docs/acceptance/ED2-06")
    FileUtils.mkdir_p(output)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, size|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: size[0], height: size[1], deviceScaleFactor: 1, mobile: size[0] < 600)
        driver.navigate.to("#{host}/workspace/solutions")
        wait.until { driver.find_elements(css: "main").any? }
        assert_includes driver.find_element(css: "main").text, "Timetable"
        refute_includes driver.find_element(css: "main").text, "Buy now"
        driver.save_screenshot(output.join("#{viewport}-marketplace.png").to_s)

        driver.navigate.to("#{host}/workspace/solutions/timetable")
        wait.until { driver.find_elements(css: "main h1").any? }
        body = driver.find_element(css: "main").text
        assert_match(/Coming soon|Not yet implemented|Explore/i, body)
        refute_includes body, "Get quote"
        driver.save_screenshot(output.join("#{viewport}-product-detail.png").to_s)

        driver.navigate.to("#{host}/workspace/billing/invoices")
        wait.until { driver.find_elements(css: "main").any? }
        assert_includes driver.find_element(css: "main").text, "No subscription invoices yet"
        driver.save_screenshot(output.join("#{viewport}-billing-empty.png").to_s)

        driver.navigate.to("#{host}/workspace/billing/subscriptions")
        wait.until { driver.find_elements(css: "main").any? }
        assert_includes driver.find_element(css: "main").text, "No commercial subscriptions"
        driver.save_screenshot(output.join("#{viewport}-subscriptions-empty.png").to_s)
      end

      # School owner must not reach Appsentrix commercial administration.
      driver.navigate.to("#{host}/platform/commercial")
      wait.until { driver.find_elements(css: "body").any? }
      assert_includes driver.page_source, "Platform operator required"
      driver.save_screenshot(output.join("desktop-platform-forbidden.png").to_s)
    ensure
      driver&.quit
    end
  end
end

# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSidebarBrowserTest < ActiveSupport::TestCase
  test "sidebar persists collapse, keeps routes active, and traps mobile focus without leaking scroll locks" do
    graph = build_org_graph!
    graph[:school_a1].update!(display_name: "Akoma International School")
    owner = create_user!(name: "Alex School Owner", phone: "+233200099802", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1440,1000")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace")
      wait.until { driver.find_elements(css: ".es-app-sidebar").any? }
      driver.execute_async_script("document.fonts.ready.then(arguments[0])")
      output = Rails.root.join("tmp/sidebar-review")
      FileUtils.mkdir_p(output)
      driver.save_screenshot(output.join("desktop.png"))

      driver.find_element(css: '.es-app-sidebar [data-group="academic"]').click
      assert driver.find_element(id: "desktop-academic-links").displayed?
      driver.find_element(css: '.es-app-sidebar [aria-label="Academic years"]').click
      wait.until { driver.current_url.end_with?("/workspace/academic_years") }
      assert_equal "page", driver.find_element(css: '.es-app-sidebar [aria-label="Academic years"]').attribute("aria-current")
      assert driver.find_element(id: "desktop-academic-links").displayed?

      driver.find_element(css: '[data-workspace-shell-target="collapseToggle"]').click
      assert_equal "Expand sidebar", driver.find_element(css: '[data-workspace-shell-target="collapseToggle"]').attribute("aria-label")
      driver.navigate.refresh
      wait.until { driver.find_element(css: ".es-app-shell").attribute("class").include?("is-collapsed") }
      wait.until { driver.find_element(css: ".es-app-sidebar").rect.width <= 70 }
      students = driver.find_element(css: '.es-app-sidebar [aria-label="Students"]')
      driver.action.move_to(students).perform
      wait.until { driver.find_element(id: "sidebar-tooltip-students").displayed? }
      driver.save_screenshot(output.join("collapsed.png"))

      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
      trigger = driver.find_element(css: '[data-workspace-shell-target="mobileTrigger"]')
      wait.until { trigger.displayed? }
      trigger.click
      wait.until { driver.find_element(id: "workspace-mobile-nav").rect.x.round.zero? }
      assert_equal "true", trigger.attribute("aria-expanded")
      assert driver.execute_script("return document.querySelector('#workspace-mobile-nav').contains(document.activeElement)")
      assert driver.execute_script("return document.querySelector('.es-app-shell').inert")
      assert_equal 390, driver.execute_script("return window.innerWidth")
      assert_operator driver.find_element(id: "workspace-mobile-nav").rect.width, :<=, 390
      assert_equal "1", driver.execute_script("return getComputedStyle(document.querySelector('.es-app-overlay')).opacity")
      refute driver.execute_script("return document.documentElement.scrollWidth > window.innerWidth")
      driver.save_screenshot(output.join("mobile.png"))

      driver.action.key_down(:shift).send_keys(:tab).key_up(:shift).perform
      assert driver.execute_script("return document.activeElement === document.querySelector('#workspace-mobile-nav [aria-label=\"Task centre\"]')")
      driver.action.send_keys(:tab).perform
      assert driver.execute_script("return document.activeElement === document.querySelector('#workspace-mobile-nav .es-app-brand')")

      driver.action.send_keys(:escape).perform
      wait.until { !driver.find_element(id: "workspace-mobile-nav").displayed? }
      assert_equal "false", trigger.attribute("aria-expanded")
      assert driver.execute_script("return document.activeElement === document.querySelector('[data-workspace-shell-target=mobileTrigger]')")
      assert_equal "", driver.execute_script("return document.body.style.overflow")

      trigger.click
      wait.until { driver.find_element(id: "workspace-mobile-nav").rect.x.round.zero? }
      driver.find_element(css: '#workspace-mobile-nav [aria-label="Students"]').click
      wait.until { driver.current_url.end_with?("/workspace/students") }
      wait.until { driver.find_element(css: ".es-app-shell").attribute("class").include?("is-collapsed") }
      wait.until { driver.execute_script("return document.querySelector('#workspace-mobile-nav').hidden") }
      assert_equal "", driver.execute_script("return document.body.style.overflow")

      driver.find_element(css: '[data-workspace-shell-target="mobileTrigger"]').click
      wait.until { driver.find_element(id: "workspace-mobile-nav").rect.x.round.zero? }
      driver.execute_cdp("Emulation.clearDeviceMetricsOverride")
      driver.manage.window.resize_to(1440, 1000)
      wait.until { driver.execute_script("return document.querySelector('#workspace-mobile-nav').hidden") }
      refute driver.execute_script("return document.querySelector('.es-app-shell').inert")
      assert_equal "", driver.execute_script("return document.body.style.overflow")
      refute driver.execute_script("return document.documentElement.scrollWidth > window.innerWidth")
    rescue StandardError
      driver.save_screenshot(output.join("failure.png")) if output
      raise
    ensure
      driver.quit
    end
  end
end

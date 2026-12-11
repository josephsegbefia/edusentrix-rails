# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceCampusProfileBrowserTest < ActiveSupport::TestCase
  test "campus profile and edit remain responsive and recover from validation" do
    graph = build_org_graph!
    campus = graph[:campus_a1_main]
    campus.update!(display_name: "Akoma Ridge Campus", location_label: "Ridge, Accra", address_line: "14 Ridge Road, near the community library", contact_email: "campus.office@example.test", contact_phone_e164: "+233200099881")
    owner = create_user!(name: "Campus Profile Owner", phone: "+233200099882", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: graph[:school_a1], scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/campus-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    path = "#{host}/workspace/campuses/#{campus.id}"
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        driver.navigate.to(path)
        assert_fits(driver, dimensions[0])
        assert_equal 2, driver.find_elements(css: ".es-details-card--profile").size
        capture(driver, output.join("#{viewport}-profile.png"))
        open_dialog(driver, wait)
        assert_dialog_fits(driver)
        assert_equal "+233200099881", driver.find_element(id: "campus_contact_phone_e164").attribute("value")
        driver.action.send_keys(:tab).perform
        assert driver.execute_script("return document.getElementById('edit-campus-dialog').contains(document.activeElement)")
        driver.action.key_down(:shift).send_keys(:tab).key_up(:shift).perform
        capture(driver, output.join("#{viewport}-edit-dialog.png"))
        driver.action.send_keys(:escape).perform
        assert_equal "edit-campus-dialog", driver.switch_to.active_element.attribute("aria-controls")
        assert_equal "Akoma Ridge Campus", campus.reload.display_name
        driver.navigate.to("#{path}/edit")
        assert_fits(driver, dimensions[0])
        capture(driver, output.join("#{viewport}-standalone-edit.png"))
      end
      driver.navigate.to(path)
      open_dialog(driver, wait)
      country = driver.find_element(id: "campus_contact_phone_e164-country-trigger")
      driver.execute_script("arguments[0].scrollIntoView({block:'center'})", country)
      country.click
      wait.until { driver.find_element(id: "campus_contact_phone_e164-country-panel").displayed? }
      driver.action.send_keys(:escape).perform
      assert driver.find_element(id: "edit-campus-dialog").displayed?
      location = driver.find_element(id: "campus_location_label")
      location.clear
      location.send_keys("East Legon, Accra")
      driver.execute_script("document.querySelector('#edit-campus-dialog form').addEventListener('formdata', e => e.formData.set('campus[display_name]', ''), {once:true})")
      driver.execute_cdp("Network.enable")
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 800, downloadThroughput: -1, uploadThroughput: -1)
      driver.find_element(css: '#edit-campus-dialog [type="submit"]').click
      wait.until { !driver.find_element(css: '#edit-campus-dialog [type="submit"]').enabled? }
      assert_equal "Saving…", driver.find_element(css: '#edit-campus-dialog [type="submit"]').attribute("value")
      capture(driver, output.join("mobile-saving.png"))
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
      wait.until { driver.find_elements(css: ".es-form-errors").any? }
      assert_dialog_fits(driver)
      assert_equal "Akoma Ridge Campus", driver.find_element(css: "main h1").text
      assert_equal "East Legon, Accra", driver.find_element(id: "campus_location_label").attribute("value")
      assert_equal "Ridge, Accra", campus.reload.location_label
      capture(driver, output.join("mobile-edit-error.png"))
      driver.find_element(id: "campus_display_name").send_keys("Akoma East Campus")
      driver.find_element(css: '#edit-campus-dialog [type="submit"]').click
      wait.until do
        begin
          driver.find_element(css: "main h1").text == "Akoma East Campus"
        rescue Selenium::WebDriver::Error::StaleElementReferenceError
          false
        end
      end
      assert_equal "East Legon, Accra", campus.reload.location_label
      assert_equal "+233200099881", campus.contact_phone_e164
      assert_equal graph[:school_a1].id, campus.school_id
      capture(driver, output.join("mobile-saved.png"))
      driver.find_element(css: 'main a[href$="/schools/'+graph[:school_a1].id+'"]').click
      wait.until { driver.current_url.end_with?("/schools/#{graph[:school_a1].id}") }
      driver.navigate.to(path)
      driver.find_element(css: 'main a[href$="/campuses"]').click
      wait.until { driver.current_url.end_with?("/workspace/campuses") }

      campus.update!(display_name: "Akoma Learning Centre With A Longer Campus Name", location_label: nil, address_line: nil, contact_email: nil, contact_phone_e164: nil)
      driver.navigate.to(path)
      assert_fits(driver, 390)
      assert_match(/Address not added/, driver.find_element(css: "main").text)
      assert_match(/Email not added/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-missing-details.png"))
      open_dialog(driver, wait)
      assert_dialog_fits(driver)
      capture(driver, output.join("mobile-empty-edit.png"))
      driver.action.send_keys(:escape).perform
      teacher = create_user!(name: "Campus Teacher", phone: "+233200099883", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: graph[:org_a], school: graph[:school_a1], scope_type: "school", roles: %w[teacher])
      teacher_session = Auth::SessionManager.create_session!(user: teacher, membership: teacher_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: teacher_session.raw_token, path: "/")
      driver.navigate.to(path)
      assert_equal "#{host}/workspace", driver.current_url
      assert_match(/You do not have permission/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-permission.png"))
      errors = driver.logs.get(:browser).select { |entry| entry.level == "SEVERE" && !entry.message.include?("422") }
      assert_empty errors, errors.map(&:message).join("\n")
    rescue StandardError, Minitest::Assertion
      driver.save_screenshot(output.join("failure.png"))
      raise
    ensure
      driver.quit
    end
  end

  private

  def assert_fits(driver, width)
    assert_equal width, driver.execute_script("return innerWidth")
    refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
    assert_equal 1, driver.find_elements(css: "main h1").size
  end

  def open_dialog(driver, wait)
    driver.find_element(css: '[aria-controls="edit-campus-dialog"]').click
    wait.until { driver.find_element(id: "edit-campus-dialog").displayed? }
  end

  def assert_dialog_fits(driver)
    bounds = driver.execute_script("const d=document.getElementById('edit-campus-dialog'),r=d.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom,overflow:d.scrollWidth>d.clientWidth}")
    assert_operator bounds["left"], :>=, 0
    assert_operator bounds["right"], :<=, bounds["width"]
    assert_operator bounds["top"], :>=, 0
    assert_operator bounds["bottom"], :<=, bounds["height"]
    assert_operator bounds["footer"], :<=, bounds["height"]
    refute bounds["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all([document.fonts.ready,...Array.from(document.images).map(i=>i.decode().catch(()=>{}))]).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.find_elements(css: "#edit-campus-dialog:not([hidden])").any?
      driver.save_screenshot(path)
    else
      size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
      shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
      File.binwrite(path, Base64.decode64(shot.fetch("data")))
    end
  end
end

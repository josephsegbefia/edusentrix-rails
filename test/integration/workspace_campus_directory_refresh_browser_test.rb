# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceCampusDirectoryRefreshBrowserTest < ActiveSupport::TestCase
  test "campus directory and create flow fit all workspace viewports" do
    graph = build_org_graph!
    graph[:org_a].update!(governance_mode: "educational_organisation")
    owner = create_user!(name: "Campus Directory Owner", phone: "+233200099921", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], scope_type: "organisation", roles: %w[organisation_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    27.times { |index| Campus.create!(school: graph[:school_a1], display_name: "Learning Campus #{format('%02d', index)}", location_label: index.even? ? "Accra" : nil, address_line: "14 Community Road, near the school library", contact_email: index.even? ? "office.campus@example.test" : nil, status: %w[active active active suspended archived][index % 5]) }
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/campus-directory-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        %w[cards table].each do |view|
          driver.navigate.to("#{host}/workspace/campuses?view=#{view}&page=999")
          assert_fits(driver, dimensions[0])
          assert driver.find_element(css: ".es-pagination").displayed?
          capture(driver, output.join("#{viewport}-#{view}.png"))
        end
        open_dialog(driver, wait)
        assert_dialog_fits(driver)
        driver.action.send_keys(:tab).perform
        assert driver.execute_script("return document.getElementById('add-campus-dialog').contains(document.activeElement)")
        capture(driver, output.join("#{viewport}-add-campus.png"))
        driver.action.send_keys(:escape).perform
        assert_equal "add-campus-dialog", driver.switch_to.active_element.attribute("aria-controls")
      end
      driver.navigate.to("#{host}/workspace/campuses")
      driver.find_element(css: '[data-action="directory-chrome#toggleFilters"]').click
      choose(driver, wait, "school_id", graph[:school_a2].id)
      driver.find_element(css: '#campus-advanced-filters button[type="submit"]').click
      wait.until { driver.current_url.include?(graph[:school_a2].id) }
      assert_equal 1, driver.find_elements(css: ".es-campus-card").size
      capture(driver, output.join("mobile-filtered.png"))
      open_dialog(driver, wait)
      choose(driver, wait, "campus_school_id", graph[:school_a2].id)
      driver.find_element(id: "campus_display_name").send_keys("New Ridge Campus")
      driver.find_element(id: "campus_location_label").send_keys("Ridge, Accra")
      driver.execute_script("document.querySelector('#add-campus-dialog form').addEventListener('formdata', e => e.formData.set('campus[display_name]', ''), {once:true})")
      driver.execute_cdp("Network.enable")
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 800, downloadThroughput: -1, uploadThroughput: -1)
      driver.find_element(css: '#add-campus-dialog [type="submit"]').click
      wait.until { !driver.find_element(css: '#add-campus-dialog [type="submit"]').enabled? }
      assert_equal "Saving…", driver.find_element(css: '#add-campus-dialog [type="submit"]').attribute("value")
      capture(driver, output.join("mobile-saving.png"))
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
      wait.until { driver.find_elements(css: ".es-form-errors").any? }
      assert_dialog_fits(driver)
      capture(driver, output.join("mobile-error.png"))
      assert_equal "Ridge, Accra", driver.find_element(id: "campus_location_label").attribute("value")
      driver.find_element(id: "campus_display_name").send_keys("New Ridge Campus")
      assert_difference "Campus.count", 1 do
        driver.find_element(css: '#add-campus-dialog [type="submit"]').click
        wait.until { driver.find_element(css: "main h1").text == "New Ridge Campus" }
      end
      assert_equal graph[:school_a2].id, Campus.find_by!(display_name: "New Ridge Campus").school_id
      capture(driver, output.join("mobile-created.png"))
      driver.navigate.to("#{host}/workspace/campuses?q=NoMatchingCampus")
      assert_fits(driver, 390)
      assert driver.find_element(css: "main img").displayed?
      capture(driver, output.join("mobile-search-empty.png"))
      empty_membership = create_membership!(user: owner, organisation: graph[:org_b], school: graph[:school_b1], scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/campuses")
      assert_fits(driver, 390)
      assert driver.find_element(css: "main img").displayed?
      capture(driver, output.join("mobile-empty.png"))
      teacher = create_user!(name: "Campus Teacher", phone: "+233200099922", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: graph[:org_a], school: graph[:school_a1], scope_type: "school", roles: %w[teacher])
      teacher_session = Auth::SessionManager.create_session!(user: teacher, membership: teacher_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: teacher_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/campuses")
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
    trigger = driver.find_element(css: '[aria-controls="add-campus-dialog"]')
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: "add-campus-dialog").displayed? }
  end

  def choose(driver, wait, id, value)
    trigger = driver.find_element(id: "#{id}-trigger")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: "#{id}-panel").displayed? }
    driver.find_element(css: "##{id}-panel [data-value='#{value}']").click
  end

  def assert_dialog_fits(driver)
    r = driver.execute_script("const d=document.getElementById('add-campus-dialog'),r=d.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom,overflow:d.scrollWidth>d.clientWidth}")
    assert_operator r["left"], :>=, 0
    assert_operator r["right"], :<=, r["width"]
    assert_operator r["top"], :>=, 0
    assert_operator r["bottom"], :<=, r["height"]
    assert_operator r["footer"], :<=, r["height"]
    refute r["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all([document.fonts.ready,...Array.from(document.images).map(i=>i.decode().catch(()=>{}))]).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.find_elements(css: "#add-campus-dialog:not([hidden])").any?
      driver.save_screenshot(path)
    else
      size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
      shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
      File.binwrite(path, Base64.decode64(shot.fetch("data")))
    end
  end
end

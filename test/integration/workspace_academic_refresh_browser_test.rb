# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceAcademicRefreshBrowserTest < ActiveSupport::TestCase
  test "academic setup pages share responsive records dialogs previews and creation flows" do
    graph = build_org_graph!
    school, organisation, campus = graph.values_at(:school_a1, :org_a, :campus_a1_main)
    owner = create_user!(name: "Alex Academic Owner", phone: "+233200099819", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    configurator = Institutions::EducationLevelConfigurator.new(school: school)
    keys = configurator.templates.select { |level| level.band == "primary" }.first(2).map(&:key)
    levels = configurator.activate!(selected_keys: keys)
    year = AcademicYear.create!(organisation: organisation, school: school, name: "2026/2027", starts_on: "2026-09-01", ends_on: "2027-07-31", status: "active")
    27.times { |index| ClassSection.create!(organisation: organisation, school: school, campus: campus, academic_year: year, education_level: levels.first, name: "Existing #{format('%02d', index)}", status: "active") }
    50.times { |index| Subject.create!(organisation: organisation, school: school, name: "Subject #{format('%02d', index)}", status: "active") }
    pages = { "academic_years" => %w[create-academic-year-dialog], "education_levels" => %w[configure-levels-dialog custom-level-dialog], "class_sections" => %w[bulk-classes-dialog add-class-dialog], "subjects" => %w[add-subject-dialog curriculum-subjects-dialog] }

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/academic-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        pages.each do |page, dialogs|
          path = "#{host}/workspace/#{page}"
          driver.navigate.to("#{path}?page=999")
          wait.until { driver.find_elements(css: ".es-academic-card").any? }
          driver.execute_async_script("document.fonts.ready.then(arguments[0])")
          assert_fits(driver, dimensions[0])
          assert_equal 1, driver.find_elements(css: "main h1").size
          assert_equal 4, driver.find_elements(css: ".es-academic-nav a").size
          assert_equal 1, driver.find_elements(css: '.es-academic-nav [aria-current="page"]').size
          assert_equal "0s", driver.execute_script("return getComputedStyle(document.querySelector('.es-academic-card')).transitionDuration")
          capture(driver, output.join("#{viewport}-#{page}.png"))
          if %w[class_sections subjects].include?(page)
            assert driver.find_element(css: ".es-pagination").displayed?
            driver.navigate.to("#{path}?view=table&page=2")
            wait.until { driver.execute_script("return innerWidth") == dimensions[0] }
            assert_fits(driver, dimensions[0])
            capture(driver, output.join("#{viewport}-#{page}-table.png"))
          end
          dialogs.each do |id|
            open_dialog(driver, wait, id)
            assert_modal_fits(driver, id)
            driver.action.send_keys(:tab).perform
            assert driver.execute_script("return document.getElementById(arguments[0]).contains(document.activeElement)", id)
            driver.action.key_down(:shift).send_keys(:tab).key_up(:shift).perform
            assert driver.execute_script("return document.getElementById(arguments[0]).contains(document.activeElement)", id)
            capture(driver, output.join("#{viewport}-#{id}.png"))
            driver.action.send_keys(:escape).perform
            assert_equal id, driver.execute_script("return document.activeElement.getAttribute('aria-controls')")
          end
        end
      end

      # Stage selection is a local choice until the explicit confirmation.
      driver.navigate.to("#{host}/workspace/education_levels")
      open_dialog(driver, wait, "configure-levels-dialog")
      assert_no_difference "EducationLevel.count" do
        driver.find_element(css: '[data-academic-stage] button[type="button"]').click
      end
      assert driver.execute_script("return Array.from(document.querySelector('[data-academic-stage]').querySelectorAll('input[type=checkbox]:not(:disabled)')).every(input => input.checked)")
      driver.action.send_keys(:escape).perform
      open_dialog(driver, wait, "custom-level-dialog")
      driver.find_element(css: '#custom-level-dialog input[name="name"]').send_keys("Bridge Programme")
      assert_difference "EducationLevel.count", 1 do
        submit(driver, "custom-level-dialog")
        wait.until { !driver.find_element(id: "custom-level-dialog").displayed? }
      end
      assert EducationLevel.exists?(school: school, name: "Bridge Programme")

      # Exercise the year draft over real frame responses; only confirmation saves.
      driver.navigate.to("#{host}/workspace/academic_years")
      open_dialog(driver, wait, "create-academic-year-dialog")
      driver.execute_cdp("Network.enable")
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 800, downloadThroughput: -1, uploadThroughput: -1)
      assert_no_difference "AcademicYear.count" do
        submit(driver, "create-academic-year-dialog")
        wait.until { !driver.find_element(css: '#create-academic-year-dialog [type="submit"]').enabled? }
        assert_equal "Saving…", driver.find_element(css: '#create-academic-year-dialog [type="submit"]').attribute("value")
        capture(driver, output.join("mobile-year-saving.png"))
        driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
        wait.until { driver.find_elements(css: "#create-academic-year-dialog .es-form-errors").any? }
      end
      driver.find_element(id: "academic_year_name").clear
      driver.find_element(id: "academic_year_name").send_keys("2027/2028")
      set_value(driver, "academic_year[starts_on]", "2027-09-01")
      set_value(driver, "academic_year[ends_on]", "2028-07-31")
      submit(driver, "create-academic-year-dialog")
      wait.until { driver.find_elements(id: "period_count").any? }
      assert_equal 3, driver.find_elements(css: ".es-setup-period").size
      assert_modal_fits(driver, "create-academic-year-dialog")
      capture(driver, output.join("mobile-year-structure.png"))
      trigger = driver.find_element(css: "#create-academic-year-dialog .es-datepicker__trigger")
      driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
      trigger.click
      wait.until { driver.find_elements(css: ".es-datepicker__calendar:not([hidden])").any? }
      driver.action.send_keys(:escape).perform
      assert driver.find_element(id: "create-academic-year-dialog").displayed?
      driver.find_element(id: "period_name_0").clear
      driver.find_element(id: "period_name_0").send_keys("First learning block")
      assert_no_difference "AcademicYear.count" do
        submit(driver, "create-academic-year-dialog")
        wait.until { driver.find_elements(css: ".es-setup-review-list").any? }
      end
      capture(driver, output.join("mobile-year-review.png"))
      assert_difference "AcademicYear.count", 1 do
        submit(driver, "create-academic-year-dialog")
        wait.until { driver.current_url.match?(%r{/workspace/academic_years/[\w-]+$}) }
      end
      created_year = AcademicYear.find_by!(school: school, name: "2027/2028")
      assert_equal 3, created_year.academic_periods.count
      assert_equal "First learning block", created_year.academic_periods.order(:position).first.name
      assert_equal "active", year.reload.status

      driver.navigate.to("#{host}/workspace/class_sections")
      open_dialog(driver, wait, "add-class-dialog")
      choose(driver, wait, "class_section_education_level_id", levels.first.id)
      driver.find_element(id: "class_section_name").send_keys("Creative A")
      driver.execute_script("document.querySelector('#add-class-dialog form').addEventListener('formdata', e => e.formData.set('class_section[name]', ''), {once:true})")
      assert_no_difference "ClassSection.count" do
        submit(driver, "add-class-dialog")
        wait.until { driver.find_elements(css: "#add-class-dialog .es-form-errors").any? }
      end
      capture(driver, output.join("mobile-class-error.png"))
      assert driver.find_element(id: "add-class-dialog").displayed?
      driver.find_element(id: "class_section_name").send_keys("Creative A")
      assert_difference "ClassSection.count", 1 do
        submit(driver, "add-class-dialog")
        wait.until { driver.current_url.match?(%r{/workspace/class_sections/[\w-]+$}) }
      end

      driver.navigate.to("#{host}/workspace/class_sections")
      open_dialog(driver, wait, "bulk-classes-dialog")
      submit(driver, "bulk-classes-dialog")
      wait.until { driver.find_elements(css: "[data-academic-level]").any? }
      driver.find_elements(css: '[data-academic-level] input[type="checkbox"]').drop(1).each(&:click)
      streams = driver.find_element(id: "bulk_streams_0")
      streams.clear
      streams.send_keys("2")
      assert_no_difference "ClassSection.count" do
        submit(driver, "bulk-classes-dialog")
        wait.until { driver.find_elements(css: "#bulk-classes-dialog .es-setup-review-list").any? }
      end
      assert_equal 2, driver.find_elements(css: "#bulk-classes-dialog .es-setup-review-list li").size
      capture(driver, output.join("mobile-bulk-review.png"))
      assert_difference "ClassSection.count", 2 do
        submit(driver, "bulk-classes-dialog")
        wait.until { !driver.find_element(id: "bulk-classes-dialog").displayed? }
      end

      driver.navigate.to("#{host}/workspace/subjects")
      open_dialog(driver, wait, "add-subject-dialog")
      driver.find_element(id: "subject_name").send_keys("Robotics Lab")
      driver.execute_script("document.querySelector('#add-subject-dialog form').addEventListener('formdata', e => e.formData.set('subject[name]', ''), {once:true})")
      assert_no_difference "Subject.count" do
        submit(driver, "add-subject-dialog")
        wait.until { driver.find_elements(css: "#add-subject-dialog .es-form-errors").any? }
      end
      capture(driver, output.join("mobile-subject-error.png"))
      driver.find_element(id: "subject_name").send_keys("Robotics Lab")
      assert_difference "Subject.count", 1 do
        submit(driver, "add-subject-dialog")
        wait.until { driver.current_url.match?(%r{/workspace/subjects/[\w-]+$}) }
      end
      driver.navigate.to("#{host}/workspace/subjects")
      open_dialog(driver, wait, "curriculum-subjects-dialog")
      driver.execute_script(<<~JS, levels.first.id)
        document.querySelectorAll('#curriculum-subjects-dialog input[type=checkbox]').forEach(input => {
          if (input.name === 'subject_names[]') input.checked = ['Mathematics', 'English'].includes(input.value);
          if (input.name === 'education_level_ids[]') input.checked = input.value === arguments[0];
          input.dispatchEvent(new Event('change', {bubbles:true}));
        });
      JS
      assert_modal_fits(driver, "curriculum-subjects-dialog")
      capture(driver, output.join("mobile-offerings-selection.png"))
      previous_offerings = SubjectOffering.count
      submit(driver, "curriculum-subjects-dialog")
      wait.until { !driver.find_element(id: "curriculum-subjects-dialog").displayed? }
      assert_operator SubjectOffering.count, :>, previous_offerings
      assert SubjectOffering.where(school: school, education_level: levels.first).exists?
      assert SubjectOffering.where(school: school).where.not(class_section_id: nil).exists?

      empty_school = School.create!(organisation: organisation, display_name: "Cedarfield School", school_classification: "mixed", country_code: "GH", timezone: "Africa/Accra")
      empty_membership = create_membership!(user: owner, organisation: organisation, school: empty_school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      pages.each_key do |page|
        driver.navigate.to("#{host}/workspace/#{page}")
        assert_fits(driver, 390)
        assert driver.find_element(css: "main img").displayed?
        capture(driver, output.join("mobile-empty-#{page}.png"))
      end
      open_dialog(driver, wait, "curriculum-subjects-dialog")
      refute driver.find_element(css: '#curriculum-subjects-dialog button[type="submit"]').enabled?
      assert_match(/Create an academic year/, driver.find_element(id: "curriculum-subjects-dialog").text)
      driver.action.send_keys(:escape).perform

      restricted_user = create_user!(name: "Casey Restricted", phone: "+233200099820", phone_verified_at: Time.current)
      restricted_membership = create_membership!(user: restricted_user, organisation: organisation, school: school, scope_type: "school", roles: %w[teacher])
      restricted_session = Auth::SessionManager.create_session!(user: restricted_user, membership: restricted_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: restricted_session.raw_token, path: "/")
      pages.each_key do |page|
        driver.navigate.to("#{host}/workspace/#{page}")
        assert_equal "#{host}/workspace", driver.current_url
        assert_match(/You do not have permission/, driver.find_element(css: "main").text)
      end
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
  end

  def open_dialog(driver, wait, id)
    trigger = driver.find_element(css: "[aria-controls='#{id}']")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: id).displayed? }
  end

  def assert_modal_fits(driver, id)
    rect = driver.execute_script("const d=document.getElementById(arguments[0]), r=d.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,overflow:d.scrollWidth>d.clientWidth,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom}", id)
    assert_operator rect["left"], :>=, 0
    assert_operator rect["right"], :<=, rect["width"]
    assert_operator rect["top"], :>=, 0
    assert_operator rect["bottom"], :<=, rect["height"]
    assert_operator rect["footer"], :<=, rect["height"]
    refute rect["overflow"]
  end

  def submit(driver, id)
    driver.find_element(css: "##{id} [type='submit']").click
  end

  def choose(driver, wait, id, value)
    trigger = driver.find_element(id: "#{id}-trigger")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: "#{id}-panel").displayed? }
    driver.find_element(css: "##{id}-panel [role='option'][data-value='#{value}']").click
  end

  def set_value(driver, name, value)
    driver.execute_script("const input=Array.from(document.querySelectorAll('input')).find(i=>i.name===arguments[0]);input.value=arguments[1];input.dispatchEvent(new Event('change',{bubbles:true}))", name, value)
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all(Array.from(document.images).map(i=>i.decode().catch(()=>{}))).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.execute_script("return !!document.querySelector('.es-dialog:not([hidden])')")
      driver.save_screenshot(path)
      return
    end
    size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
    shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(shot.fetch("data")))
  end
end

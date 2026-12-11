# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceStudentsBrowserTest < ActiveSupport::TestCase
  test "student directory pagination registration and CSV review work across screen sizes" do
    graph = build_org_graph!
    school, organisation, campus = graph.values_at(:school_a1, :org_a, :campus_a1_main)
    school.update!(display_name: "Akoma International School")
    owner = create_user!(name: "Alex School Owner", phone: "+233200099816", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Institutions::EducationLevelSeeder.seed_for_school!(school)
    year = AcademicYear.create!(organisation: organisation, school: school, name: "2026 / 2027", starts_on: "2026-09-01", ends_on: "2027-07-31", status: "active")
    section = ClassSection.create!(organisation: organisation, school: school, campus: campus, academic_year: year, education_level: school.education_levels.first, name: "Primary 5 A", status: "active")
    guardian = Guardian.create!(organisation: organisation, school: school, display_name: "Akosua Family Contact", status: "active")
    53.times do |index|
      Student.create!(organisation: organisation, school: school, primary_campus: campus, given_name: index == 52 ? "Amina-Anne with an exceptionally long given name" : "Amina", family_name: "Learner#{format('%03d', index)}", student_identifier: "DIR#{index}", gender: "female", status: "active")
    end

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/students-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/students?q=Learner&view=table&gender=female")
      wait.until { driver.find_elements(css: ".es-pagination").any? }
      assert_equal 24, driver.find_elements(css: ".es-directory-table tbody tr").size
      assert_includes driver.find_element(css: ".es-pagination__summary").text, "1–24 of 53"
      driver.find_element(css: '.es-pagination a[rel="next"]').click
      wait.until {
        summary = driver.find_elements(css: ".es-pagination__summary").first
        summary&.text&.include?("25–48")
      }
      assert_includes driver.current_url, "q=Learner"
      assert_includes driver.current_url, "view=table"
      assert_includes driver.current_url, "gender=female"
      driver.find_element(css: '.es-pagination a[aria-label="Go to page 3"]').click
      wait.until {
        text = driver.execute_script("return document.querySelector('.es-pagination__summary')?.textContent || ''")
        text.include?("49–53")
      }
      assert_equal 5, driver.find_elements(css: ".es-directory-table tbody tr").size
      resize(driver, 1440, 1000)
      capture(driver, output.join("desktop-table.png"))

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        resize(driver, *dimensions)
        driver.navigate.to("#{host}/workspace/students?page=3")
        wait.until { driver.find_elements(css: ".es-person-card").size == 5 }
        driver.execute_async_script("document.fonts.ready.then(arguments[0])")
        assert_equal 4, driver.find_elements(css: ".es-metric-card").size
        assert_equal 1, driver.find_elements(css: "main h1").size
        assert_fits(driver, dimensions.first)
        capture(driver, output.join("#{viewport}-directory.png"))
        verify_contrast(driver, [ [ ".es-directory-tab.is-active", ".es-directory-tab.is-active" ], [ ".es-pagination__page.is-current", ".es-pagination__page.is-current" ], [ ".es-person-card__subtitle", ".es-person-card" ] ])
        driver.find_element(css: '[aria-controls="student-advanced-filters"]').click
        assert driver.find_element(id: "student-advanced-filters").displayed?
        assert_fits(driver, dimensions.first)
        capture(driver, output.join("#{viewport}-filters.png"))
        driver.find_element(css: '[aria-controls="student-advanced-filters"]').click
        open_dialog(driver, "import-students-dialog")
        wait.until { driver.find_element(id: "import-students-dialog").displayed? }
        assert_dialog_fits(driver, "import-students-dialog")
        driver.find_element(css: '#import-students-dialog [aria-label="Close dialog"]').send_keys([ :shift, :tab ])
        assert_equal "submit", driver.execute_script("return document.activeElement.type")
        driver.action.send_keys(:tab).perform
        assert_equal "Close dialog", driver.execute_script("return document.activeElement.getAttribute('aria-label')")
        capture(driver, output.join("#{viewport}-import.png"))
        driver.action.send_keys(:escape).perform
        assert_equal "import-students-dialog", driver.execute_script("return document.activeElement.getAttribute('aria-controls')")
        open_dialog(driver, "register-student-dialog")
        wait.until { driver.find_elements(id: "personal_given_name").any? }
        assert_dialog_fits(driver, "register-student-dialog")
        capture(driver, output.join("#{viewport}-registration.png"))
        driver.action.send_keys(:escape).perform
      end

      resize(driver, 1440, 1000)
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
      motion = driver.execute_script("return { reduced: matchMedia('(prefers-reduced-motion: reduce)').matches, durations: ['.es-person-card', '.es-directory-tab'].map((selector) => [selector, getComputedStyle(document.querySelector(selector)).transitionDuration]) }")
      assert motion["reduced"], motion.inspect
      motion["durations"].each { |selector, duration| assert duration.split(",").all? { |value| value.to_f.zero? }, "#{selector}: #{duration}" }
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [])
      open_dialog(driver, "register-student-dialog")
      wait.until { driver.find_element(id: "personal_given_name").displayed? }
      submit_registration(driver)
      assert_equal "personal_given_name", driver.execute_script("return document.activeElement.id")
      driver.find_element(id: "personal_given_name").send_keys("Ama")
      driver.find_element(id: "personal_family_name").send_keys("Registration")
      driver.find_element(id: "personal_student_identifier").send_keys("DIR0")
      watch_submit(driver)
      submit_registration(driver)
      wait.until { driver.find_elements(id: "placement_campus_id-trigger").any? }
      assert driver.execute_script("return window.studentSubmitting.disabled && window.studentSubmitting.label.includes('Saving')")
      verify_contrast(driver, [ [ "#register-student-dialog .es-form-wizard__intro p", "#register-student-dialog" ] ])
      assert driver.execute_script("return document.activeElement.hasAttribute('data-registration-heading')")
      choose(driver, wait, "placement_campus_id", campus.id)
      choose(driver, wait, "placement_academic_year_id", year.id)
      choose(driver, wait, "placement_class_section_id", section.id)
      resize(driver, 390, 844)
      assert_dialog_fits(driver, "register-student-dialog")
      capture(driver, output.join("mobile-placement.png"))
      driver.find_element(css: "#register-student-dialog .es-datepicker__trigger").click
      wait.until { driver.find_elements(css: ".es-datepicker__calendar:not([hidden])").any? }
      capture(driver, output.join("mobile-datepicker.png"))
      driver.action.send_keys(:escape).perform
      assert driver.find_element(id: "register-student-dialog").displayed?
      submit_registration(driver)
      wait.until { driver.find_elements(id: "student_existing_guardian-trigger").any? }
      choose(driver, wait, "student_existing_guardian", guardian.id)
      driver.find_element(id: "student_guardian_name").send_keys("Kofi Family Contact")
      driver.find_element(id: "student_guardian_email").send_keys("guardian@example.test")
      capture(driver, output.join("mobile-guardians.png"))
      submit_registration(driver)
      wait.until { driver.find_elements(css: 'textarea[name="additional[notes]"]').any? }
      driver.find_element(css: 'textarea[name="additional[notes]"]').send_keys("Prefers the front row.")
      submit_registration(driver)
      wait.until { driver.find_elements(css: ".es-registration-review").any? }
      capture(driver, output.join("mobile-review.png"))
      assert_no_difference "Student.count" do
        submit_registration(driver)
        wait.until { driver.find_elements(css: "#register-student-dialog .es-form-errors").any? }
      end
      assert driver.find_element(id: "register-student-dialog").displayed?
      assert_includes driver.find_element(css: "#register-student-dialog .es-form-errors").text, "already been taken"
      capture(driver, output.join("mobile-registration-error.png"))
      driver.find_element(css: '#register-student-dialog a[aria-label="Step 1: Personal"]').click
      wait.until { driver.find_elements(id: "personal_student_identifier").any? }
      field = driver.find_element(id: "personal_student_identifier")
      field.clear
      field.send_keys("NEW555")
      submit_registration(driver)
      wait.until { driver.find_elements(id: "placement_campus_id-trigger").any? }
      assert_equal campus.id, driver.find_element(id: "placement_campus_id-native").attribute("value")
      submit_registration(driver)
      wait.until { driver.find_elements(id: "student_guardian_name").any? }
      assert_equal "Kofi Family Contact", driver.find_element(id: "student_guardian_name").attribute("value")
      submit_registration(driver)
      wait.until { driver.find_elements(css: 'textarea[name="additional[notes]"]').any? }
      assert_equal "Prefers the front row.", driver.find_element(css: 'textarea[name="additional[notes]"]').attribute("value")
      submit_registration(driver)
      wait.until { driver.find_elements(css: ".es-registration-review").any? }
      assert_difference "Student.count", 1 do
        submit_registration(driver)
        wait.until { driver.current_url.match?(%r{/workspace/students/[\w-]+$}) }
      end
      added = Student.find_by!(school: school, student_identifier: "NEW555")
      assert_nil added.user_id
      assert_equal section.id, added.current_class_placement.class_section_id
      assert_equal 2, added.guardian_relationships.count
      assert added.guardian_relationships.none?(&:portal_access_authorized)

      driver.navigate.to("#{host}/workspace/students")
      open_dialog(driver, "import-students-dialog")
      mixed_csv = output.join("students-mixed.csv")
      File.write(mixed_csv, "given_name,family_name,student_identifier\nYaw,Imported,IMP01\n,A missing name,IMP02\nExisting,Learner,DIR0\n")
      input = driver.find_element(id: "student_csv_file")
      input.send_keys(mixed_csv.to_s)
      watch_submit(driver)
      assert_no_difference "Student.count" do
        driver.find_element(css: '.es-student-import button[type="submit"]').click
        wait.until { driver.find_elements(css: '[data-import-valid-rows="1"]').any? }
      end
      assert driver.execute_script("return window.studentSubmitting.disabled && window.studentSubmitting.label.includes('Checking')")
      assert_equal 1, driver.execute_script("return document.getElementById('student_csv_file').files.length")
      # All-or-nothing: mixed files stay on Preview until every row is valid.
      wait.until { driver.find_element(css: '[data-import-ready="0"]') }
      assert_equal "Preview file", driver.find_element(css: '.es-student-import button[type="submit"]').text
      assert_dialog_fits(driver, "import-students-dialog")
      capture(driver, output.join("mobile-import-preview.png"))
      bad_csv = output.join("malformed.csv")
      File.write(bad_csv, "given_name,family_name\n\"Unclosed quote,Student\n")
      input.send_keys(bad_csv.to_s)
      assert_equal "0", driver.find_element(css: '[data-student-import-target="confirm"]').attribute("value")
      driver.find_element(css: '.es-student-import button[type="submit"]').click
      wait.until { driver.find_elements(css: '[data-import-result="error"]').any? }
      capture(driver, output.join("mobile-import-error.png"))
      clean_csv = output.join("students.csv")
      File.write(clean_csv, "given_name,family_name,student_identifier\nYaw,Imported,IMP01\n")
      input.send_keys(clean_csv.to_s)
      driver.find_element(css: '.es-student-import button[type="submit"]').click
      wait.until { driver.find_element(css: '.es-student-import button[type="submit"]').text == "Import 1 student" }
      assert_difference "Student.count", 1 do
        driver.find_element(css: '.es-student-import button[type="submit"]').click
        wait.until { !driver.find_element(id: "import-students-dialog").displayed? || driver.find_elements(css: '[data-import-result="queued"]').any? || Student.exists?(school: school, student_identifier: "IMP01") }
      end
      # Durable import may complete via background job — wait for persistence.
      wait.until { Student.exists?(school: school, student_identifier: "IMP01") }
      capture(driver, output.join("mobile-import-success.png"))

      driver.navigate.to("#{host}/workspace/students?q=NoSuchLearner")
      assert_includes driver.find_element(css: "main").text, "No students match"
      capture(driver, output.join("mobile-no-results.png"))
      PermissionOverride.create!(membership: membership, permission_key: "imports.run", effect: "revoke")
      PermissionOverride.create!(membership: membership, permission_key: "exports.run", effect: "revoke")
      driver.navigate.to("#{host}/workspace/students")
      assert_empty driver.find_elements(css: '[aria-controls="import-students-dialog"]')
      assert_empty driver.find_elements(css: 'a[href*="students/export"]')
      empty_membership = create_membership!(user: owner, organisation: organisation, school: graph[:school_a2], scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/students")
      assert_includes driver.find_element(css: "main").text, "No students yet"
      assert driver.find_element(css: 'img[src*="empty-students"]').displayed?
      capture(driver, output.join("mobile-empty.png"))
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

  def resize(driver, width, height)
    driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: width < 600)
  end

  def assert_fits(driver, width)
    assert_equal width, driver.execute_script("return innerWidth")
    refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth"), "Directory must not overflow"
  end

  def assert_dialog_fits(driver, id)
    rect = driver.execute_script("const el = document.getElementById(arguments[0]); const r = el.getBoundingClientRect(); return { left: r.left, right: r.right, top: r.top, bottom: r.bottom, width: innerWidth, height: innerHeight, overflow: el.scrollWidth > el.clientWidth };", id)
    assert_operator rect["left"], :>=, 0
    assert_operator rect["right"], :<=, rect["width"]
    assert_operator rect["top"], :>=, 0
    assert_operator rect["bottom"], :<=, rect["height"]
    refute rect["overflow"], "Dialog fields must fit"
    assert driver.execute_script("return document.getElementById(arguments[0]).querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom <= innerHeight", id), "Actions must stay visible"
  end

  def choose(driver, wait, id, value)
    driver.find_element(id: "#{id}-trigger").click
    wait.until { driver.find_element(id: "#{id}-panel").displayed? }
    driver.find_element(css: "##{id}-panel [role='option'][data-value='#{value}']").click
  end

  def open_dialog(driver, id)
    button = driver.find_element(css: "[aria-controls='#{id}']")
    driver.execute_script("arguments[0].scrollIntoView({ block: 'center' })", button)
    button.click
  end

  def submit_registration(driver)
    driver.find_element(css: '#register-student-dialog button[type="submit"]').click
  end

  def watch_submit(driver)
    driver.execute_script(<<~JS)
      document.addEventListener('turbo:submit-start', (event) => {
        const button = event.detail.formSubmission.submitter;
        window.studentSubmitting = { disabled: button.disabled, label: button.textContent };
      }, { once: true });
    JS
  end

  def verify_contrast(driver, pairs)
    ratios = driver.execute_script(<<~JS, pairs)
      const ctx = document.createElement('canvas').getContext('2d');
      const lum = (value) => {
        ctx.clearRect(0,0,1,1); ctx.fillStyle = value; ctx.fillRect(0,0,1,1);
        return Array.from(ctx.getImageData(0,0,1,1).data).slice(0,3).map((v) => {
          v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4;
        }).reduce((sum,v,i) => sum + v * [.2126,.7152,.0722][i],0);
      };
      return arguments[0].map(([text,bg]) => {
        const a = lum(getComputedStyle(document.querySelector(text)).color);
        const b = lum(getComputedStyle(document.querySelector(bg)).backgroundColor);
        return (Math.max(a,b)+.05)/(Math.min(a,b)+.05);
      });
    JS
    ratios.each { |ratio| assert_operator ratio, :>=, 4.5 }
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all(Array.from(document.images).map((i) => i.decode().catch(() => {}))).then(() => requestAnimationFrame(() => requestAnimationFrame(arguments[0])))")
    size = driver.execute_script("return { width: innerWidth, height: document.querySelector('.es-dialog:not([hidden])') ? innerHeight : document.documentElement.scrollHeight }")
    screenshot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(screenshot.fetch("data")))
  end
end

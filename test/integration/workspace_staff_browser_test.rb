# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceStaffBrowserTest < ActiveSupport::TestCase
  test "staff directory modal and CSV import share the approved responsive patterns" do
    graph = build_org_graph!
    school, organisation, campus = graph.values_at(:school_a1, :org_a, :campus_a1_main)
    owner = create_user!(name: "Alex Staff Owner", phone: "+233200099818", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    team = 29.times.map { |i| StaffMember.create!(organisation: organisation, school: school, campus: campus, display_name: "Team Member #{format('%02d', i)}", employee_code: "EMP#{i}", staff_category: i.zero? ? "support" : "teacher", employment_status: i.zero? ? "inactive" : "active") }
    StaffMember.create!(organisation: organisation, school: school, display_name: "Archived Teacher", staff_category: "teacher", employment_status: "archived")
    StaffMember.create!(organisation: organisation, school: graph[:school_a2], display_name: "FOREIGNSTAFF", staff_category: "teacher", employment_status: "active")
    Institutions::EducationLevelSeeder.seed_for_school!(school)
    year = AcademicYear.create!(organisation: organisation, school: school, name: "2026 / 2027", starts_on: "2026-09-01", ends_on: "2027-07-31", status: "active")
    subject = Subject.create!(organisation: organisation, school: school, name: "Mathematics", code: "MATH", status: "active")
    ClassSection.create!(organisation: organisation, school: school, campus: campus, academic_year: year, education_level: school.education_levels.first, name: "Primary 5 A", class_teacher: team.last, status: "active")
    TeachingAssignment.create!(organisation: organisation, school: school, academic_year: year, staff_member: team.last, subject: subject, assignment_role: "subject_teacher", status: "active")

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/staff-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/staff_members?q=Team&view=table&tab=active")
      wait.until { driver.find_elements(css: ".es-pagination").any? }
      assert_equal 24, driver.find_elements(css: ".es-directory-table tbody tr").size
      driver.find_element(css: '.es-pagination a[rel="next"]').click
      wait.until { driver.find_element(css: ".es-pagination__summary").text.include?("25–28 of 28") }
      assert_includes driver.current_url, "q=Team"
      assert_includes driver.current_url, "view=table"
      assert_includes driver.current_url, "tab=active"

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, size|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: size[0], height: size[1], deviceScaleFactor: 1, mobile: size[0] < 600)
        driver.navigate.to("#{host}/workspace/staff_members?page=999")
        wait.until { driver.find_elements(css: ".es-person-card").size == 5 }
        driver.execute_async_script("document.fonts.ready.then(arguments[0])")
        assert_equal size[0], driver.execute_script("return innerWidth")
        assert_equal 4, driver.find_elements(css: ".es-metric-card").size
        refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
        assert_includes driver.find_element(css: "main").text, "Mathematics"
        assert_includes driver.find_element(css: "main").text, "Primary 5 A"
        refute_includes driver.find_element(css: "main").text, "FOREIGNSTAFF"
        capture(driver, output.join("#{viewport}-directory.png"))
        driver.find_element(css: '[aria-controls="staff-advanced-filters"]').click
        assert driver.find_element(id: "staff-advanced-filters").displayed?
        capture(driver, output.join("#{viewport}-filters.png"))
        driver.navigate.to("#{host}/workspace/staff_members?view=table&page=2")
        wait.until { driver.execute_script("return innerWidth") == size[0] }
        refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
        capture(driver, output.join("#{viewport}-table.png"))
        %w[add-staff-dialog import-staff-dialog].each do |id|
          open_dialog(driver, wait, id)
          assert_dialog_fits(driver, id)
          capture(driver, output.join("#{viewport}-#{id}.png"))
          driver.action.send_keys(:escape).perform
          assert_equal id, driver.execute_script("return document.activeElement.getAttribute('aria-controls')")
        end
      end

      open_dialog(driver, wait, "add-staff-dialog")
      next_step(driver)
      assert_equal "staff_member_display_name", driver.execute_script("return document.activeElement.id")
      driver.find_element(id: "staff_member_display_name").send_keys("Akosua New Staff")
      driver.find_element(id: "staff_member_employee_code").send_keys("NEW01")
      next_step(driver)
      driver.find_element(id: "staff_member_contact_email").send_keys("staff@example.test")
      next_step(driver)
      driver.find_element(id: "staff_notes").send_keys("Available for afternoon classes.")
      driver.execute_script("document.querySelector('.es-staff-form').addEventListener('formdata', (e) => e.formData.set('staff_member[contact_email]', 'invalid-email'), {once:true})")
      assert_no_difference "StaffMember.count" do
        driver.find_element(css: '#add-staff-dialog button[type="submit"]').click
        wait.until { driver.find_elements(css: "#add-staff-dialog .es-form-errors").any? }
      end
      assert driver.find_element(id: "add-staff-dialog").displayed?
      assert driver.find_element(id: "staff-step-1").displayed?
      assert_equal "true", driver.find_element(id: "staff_member_contact_email").attribute("aria-invalid")
      capture(driver, output.join("mobile-form-error.png"))
      email = driver.find_element(id: "staff_member_contact_email")
      email.clear
      email.send_keys("corrected@example.test")
      next_step(driver)
      assert_equal "Available for afternoon classes.", driver.find_element(id: "staff_notes").attribute("value")
      assert_no_difference [ "Invitation.count", "TeachingAssignment.count" ] do
        assert_difference "StaffMember.count", 1 do
          driver.find_element(css: '#add-staff-dialog button[type="submit"]').click
          wait.until { driver.current_url.match?(%r{/workspace/staff_members/[\w-]+$}) }
        end
      end
      saved = StaffMember.find_by!(school: school, employee_code: "NEW01")
      assert_nil saved.user_id
      assert_equal "corrected@example.test", saved.contact_email

      driver.navigate.to("#{host}/workspace/staff_members")
      open_dialog(driver, wait, "import-staff-dialog")
      mixed_csv = output.join("staff-mixed.csv")
      File.write(mixed_csv, "display_name,employee_code,subjects,homerooms\nImported Team,IMP01,Mathematics,P5\n,INVALID,,\nExisting Team,EMP0,,\n")
      input = driver.find_element(id: "staff_csv_file")
      input.send_keys(mixed_csv.to_s)
      assert_no_difference "StaffMember.count" do
        driver.find_element(css: '.es-csv-import button[type="submit"]').click
        wait.until { driver.find_elements(css: '[data-import-result="review"], [data-import-result="error"]').any? }
      end
      # Assignment columns with values are rejected; confirm stays disabled under all-or-nothing.
      assert_equal "0", driver.find_element(css: '[data-csv-import-target="confirm"]').attribute("value")
      assert_equal 1, driver.execute_script("return document.getElementById('staff_csv_file').files.length")
      capture(driver, output.join("mobile-import-preview.png"))
      malformed = output.join("malformed.csv")
      File.write(malformed, "display_name\n\"Unclosed quote\n")
      input.send_keys(malformed.to_s)
      assert_equal "0", driver.find_element(css: '[data-csv-import-target="confirm"]').attribute("value")
      driver.find_element(css: '.es-csv-import button[type="submit"]').click
      wait.until { driver.find_elements(css: '[data-import-result="error"]').any? }
      capture(driver, output.join("mobile-import-error.png"))
      clean_csv = output.join("staff.csv")
      File.write(clean_csv, "display_name,employee_code\nImported Team,IMP01\n")
      input.send_keys(clean_csv.to_s)
      driver.find_element(css: '.es-csv-import button[type="submit"]').click
      wait.until { driver.find_element(css: '.es-csv-import button[type="submit"]').text == "Import 1 staff member" }
      assert_no_difference [ "Invitation.count", "TeachingAssignment.count" ] do
        driver.find_element(css: '.es-csv-import button[type="submit"]').click
        wait.until { StaffMember.exists?(school: school, employee_code: "IMP01") }
      end
      assert_nil StaffMember.find_by!(school: school, employee_code: "IMP01").user_id
      driver.navigate.to("#{host}/workspace/staff_members?tab=archived")
      assert_equal 1, driver.find_elements(css: ".es-person-card").size
      driver.navigate.to("#{host}/workspace/staff_members?q=NobodyMatches")
      assert_includes driver.find_element(css: "main").text, "No staff match"
      capture(driver, output.join("mobile-no-results.png"))
      PermissionOverride.create!(membership: membership, permission_key: "imports.run", effect: "revoke")
      PermissionOverride.create!(membership: membership, permission_key: "exports.run", effect: "revoke")
      driver.navigate.to("#{host}/workspace/staff_members")
      assert_empty driver.find_elements(css: '[aria-controls="import-staff-dialog"]')
      assert_empty driver.find_elements(css: 'a[href*="staff_members/export"]')
      empty_school = School.create!(organisation: organisation, display_name: "Cedarfield School", school_classification: "mixed", country_code: "GH", timezone: "Africa/Accra")
      empty_membership = create_membership!(user: owner, organisation: organisation, school: empty_school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/staff_members")
      assert_includes driver.find_element(css: "main").text, "No teachers or staff yet"
      assert driver.find_element(css: 'img[src*="empty-staff"]').displayed?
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

  def next_step(driver)
    driver.find_element(css: '#add-staff-dialog [data-wizard-steps-target="next"]').click
  end

  def open_dialog(driver, wait, id)
    trigger = driver.find_element(css: "[aria-controls='#{id}']")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: id).displayed? }
  end

  def assert_dialog_fits(driver, id)
    rect = driver.execute_script("const d = document.getElementById(arguments[0]); const r = d.getBoundingClientRect(); return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,overflow:d.scrollWidth > d.clientWidth,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom};", id)
    assert_operator rect["left"], :>=, 0
    assert_operator rect["right"], :<=, rect["width"]
    assert_operator rect["top"], :>=, 0
    assert_operator rect["bottom"], :<=, rect["height"]
    assert_operator rect["footer"], :<=, rect["height"]
    refute rect["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all(Array.from(document.images).map((i) => i.decode().catch(() => {}))).then(() => requestAnimationFrame(() => requestAnimationFrame(arguments[0])))")
    size = driver.execute_script("return {width:innerWidth,height:document.querySelector('.es-dialog:not([hidden])') ? innerHeight : document.documentElement.scrollHeight}")
    shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(shot.fetch("data")))
  end
end

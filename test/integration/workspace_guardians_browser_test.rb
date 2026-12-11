# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceGuardiansBrowserTest < ActiveSupport::TestCase
  test "guardian directory shares responsive cards pagination and recoverable form dialog" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    owner = create_user!(name: "Alex Guardian Owner", phone: "+233200099817", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    contacts = 29.times.map do |index|
      Guardian.create!(organisation: organisation, school: school, display_name: "Family Contact #{format('%02d', index)}", status: index == 0 ? "archived" : "active", contact_email: index.even? ? "family#{index}@example.test" : nil)
    end
    Guardian.create!(organisation: organisation, school: graph[:school_a2], display_name: "FOREIGNCONTACT", status: "active")
    student = Student.create!(organisation: organisation, school: school, given_name: "Ama", family_name: "Learner", status: "active")
    GuardianRelationship.create!(organisation: organisation, school: school, guardian: contacts.last, student: student, relationship_type: "parent", status: "active", portal_access_authorized: false)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/guardians-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/guardians?q=Family&view=table")
      wait.until { driver.find_elements(css: ".es-pagination").any? }
      assert_equal 24, driver.find_elements(css: ".es-directory-table tbody tr").size
      driver.find_element(css: '.es-pagination a[rel="next"]').click
      wait.until do
        begin
          driver.find_element(css: ".es-pagination__summary").text.include?("25–29 of 29")
        rescue Selenium::WebDriver::Error::StaleElementReferenceError
          false
        end
      end
      assert_includes driver.current_url, "q=Family"
      assert_includes driver.current_url, "view=table"
      assert_equal 5, driver.find_elements(css: ".es-directory-table tbody tr").size

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, size|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: size[0], height: size[1], deviceScaleFactor: 1, mobile: size[0] < 600)
        driver.navigate.to("#{host}/workspace/guardians?page=999")
        wait.until { driver.find_elements(css: ".es-person-card").size == 5 }
        driver.execute_async_script("document.fonts.ready.then(arguments[0])")
        assert_equal size[0], driver.execute_script("return innerWidth")
        assert_equal 4, driver.find_elements(css: ".es-metric-card").size
        assert_equal 1, driver.find_elements(css: "main h1").size
        refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
        assert_includes driver.find_element(css: ".es-pagination__summary").text, "25–29 of 29"
        refute_includes driver.find_element(css: "main").text, "FOREIGNCONTACT"
        assert_includes driver.find_element(css: "main").text, "1 linked student"
        capture(driver, output.join("#{viewport}-directory.png"))
        driver.navigate.to("#{host}/workspace/guardians?view=table&page=2")
        wait.until { driver.execute_script("return innerWidth") == size[0] }
        assert_equal size[0], driver.execute_script("return innerWidth")
        refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
        capture(driver, output.join("#{viewport}-table.png"))
        trigger = driver.find_element(css: '[aria-controls="add-guardian-dialog"]')
        driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
        trigger.click
        wait.until { driver.find_element(id: "add-guardian-dialog").displayed? }
        assert_modal_fits(driver)
        capture(driver, output.join("#{viewport}-modal.png"))
        driver.find_element(css: '#add-guardian-dialog [aria-label="Close dialog"]').send_keys([ :shift, :tab ])
        assert_equal "next", driver.execute_script("return document.activeElement.dataset.wizardStepsTarget")
        driver.action.send_keys(:escape).perform
        assert_equal "add-guardian-dialog", driver.execute_script("return document.activeElement.getAttribute('aria-controls')")
      end

      trigger = driver.find_element(css: '[aria-controls="add-guardian-dialog"]')
      trigger.click
      wait.until { driver.find_element(id: "add-guardian-dialog").displayed? }
      driver.find_element(css: '#add-guardian-dialog [data-wizard-steps-target="next"]').click
      assert_equal "guardian_display_name", driver.execute_script("return document.activeElement.id")
      driver.find_element(id: "guardian_display_name").send_keys("Akosua New Guardian")
      driver.find_element(css: '#add-guardian-dialog [data-wizard-steps-target="next"]').click
      driver.find_element(id: "guardian_contact_email").send_keys("family@example.test")
      driver.find_element(css: '#add-guardian-dialog [data-wizard-steps-target="next"]').click
      driver.find_element(id: "guardian_notes").send_keys("Contact after school hours.")
      driver.execute_script(<<~JS)
        const form = document.querySelector('.es-guardian-form');
        form.addEventListener('formdata', (event) => event.formData.set('guardian[contact_email]', 'invalid-email'), { once: true });
      JS
      assert_no_difference "Guardian.count" do
        driver.find_element(css: '#add-guardian-dialog button[type="submit"]').click
        wait.until { driver.find_elements(css: "#add-guardian-dialog .es-form-errors").any? }
      end
      assert driver.find_element(id: "add-guardian-dialog").displayed?
      assert driver.find_element(id: "guardian-step-1").displayed?
      assert_equal "true", driver.find_element(id: "guardian_contact_email").attribute("aria-invalid")
      capture(driver, output.join("mobile-modal-error.png"))
      email = driver.find_element(id: "guardian_contact_email")
      email.clear
      email.send_keys("corrected@example.test")
      driver.find_element(css: '#add-guardian-dialog [data-wizard-steps-target="next"]').click
      assert_equal "Contact after school hours.", driver.find_element(id: "guardian_notes").attribute("value")
      driver.execute_script(<<~JS)
        document.addEventListener('turbo:submit-start', (event) => {
          const button = event.detail.formSubmission.submitter;
          window.guardianSaving = button.disabled && button.textContent.includes('Saving');
        }, { once: true });
      JS
      assert_difference "Guardian.count", 1 do
        driver.find_element(css: '#add-guardian-dialog button[type="submit"]').click
        wait.until { driver.current_url.match?(%r{/workspace/guardians/[\w-]+$}) }
      end
      saved = Guardian.find_by!(school: school, display_name: "Akosua New Guardian")
      assert_nil saved.user_id
      assert_empty saved.guardian_relationships
      assert_equal "corrected@example.test", saved.contact_email
      assert driver.execute_script("return window.guardianSaving === true")
      driver.navigate.to("#{host}/workspace/guardians?status=archived")
      assert_equal 1, driver.find_elements(css: ".es-person-card").size
      driver.navigate.to("#{host}/workspace/guardians?q=NobodyMatches")
      assert_includes driver.find_element(css: "main").text, "No guardians match"
      capture(driver, output.join("mobile-search-empty.png"))
      empty_school = School.create!(organisation: organisation, display_name: "Cedarfield School", school_classification: "mixed", country_code: "GH", timezone: "Africa/Accra")
      empty_membership = create_membership!(user: owner, organisation: organisation, school: empty_school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/guardians")
      assert_includes driver.find_element(css: "main").text, "No guardians yet"
      assert driver.find_element(css: 'img[src*="empty-guardians"]').displayed?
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

  def assert_modal_fits(driver)
    rect = driver.execute_script("const d = document.getElementById('add-guardian-dialog'); const r = d.getBoundingClientRect(); return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,overflow:d.scrollWidth > d.clientWidth,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom};")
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

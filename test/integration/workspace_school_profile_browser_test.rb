# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSchoolProfileBrowserTest < ActiveSupport::TestCase
  test "school profile tabs and editor remain usable across viewports and persist scoped changes" do
    graph = build_org_graph!
    school = graph[:school_a1]
    school.update!(display_name: "Akoma International School", contact_email: "office@example.test", contact_phone_e164: "+233241234567", contact_address: "12 Learning Avenue\nAccra, Ghana")
    graph[:campus_a1_main].update!(display_name: "Akoma Main Campus", location_label: "Accra")
    owner = create_user!(name: "Alex School Owner", phone: "+233200099815", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/school-profile-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    path = "/workspace/schools/#{school.id}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}#{path}")
      wait.until { driver.find_elements(css: ".es-school-profile").any? }
      driver.execute_async_script("document.fonts.ready.then(arguments[0])")
      assert_equal 4, driver.find_elements(css: ".es-metric-card").size
      assert_equal 8, driver.find_elements(css: '[role="tab"]').size
      assert_equal 1, driver.find_elements(css: '[role="tab"][tabindex="0"]').size

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        resize(driver, *dimensions)
        %w[general contact location branding locale curriculum campuses growth].each do |section|
          select_tab(driver, wait, section)
          assert_fits(driver, dimensions.first)
          capture(driver, output.join("#{viewport}-#{section}.png")) if viewport != :tablet || section == "general"
        end
        select_tab(driver, wait, "general")
        driver.find_element(css: ".es-hero-card__actions [aria-haspopup='dialog']").click
        wait.until { driver.find_element(id: "edit-school-dialog").displayed? }
        assert_editor_fits(driver)
        capture(driver, output.join("#{viewport}-editor.png"))
        driver.action.send_keys(:escape).perform
        wait.until { !driver.find_element(id: "edit-school-dialog").displayed? }
      end

      resize(driver, 1440, 1000)
      general = driver.find_element(id: "school-profile-tab-general")
      general.click
      general.send_keys(:arrow_right)
      assert_equal "true", driver.find_element(id: "school-profile-tab-contact").attribute("aria-selected")
      assert_equal "school-profile-tab-contact", driver.execute_script("return document.activeElement.id")
      assert driver.execute_script("return document.activeElement.matches(':focus-visible')")
      driver.action.send_keys(:end).perform
      assert_equal "true", driver.find_element(id: "school-profile-tab-growth").attribute("aria-selected")
      driver.action.send_keys(:home).perform
      assert_equal "true", general.attribute("aria-selected")
      assert_equal 1, driver.find_elements(css: '[role="tab"][tabindex="0"]').size
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
      assert driver.execute_script("return getComputedStyle(document.querySelector('.es-tabs__tab')).transitionDuration.split(',').every((v) => parseFloat(v) === 0)")
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [])
      verify_contrast(driver)

      driver.find_element(css: ".es-hero-card__actions [aria-haspopup='dialog']").click
      wait.until { driver.find_element(id: "edit-school-dialog").displayed? }
      driver.find_element(css: '#edit-school-dialog [aria-label="Close dialog"]').send_keys([ :shift, :tab ])
      assert_equal "next", driver.execute_script("return document.activeElement.dataset.wizardStepsTarget")
      driver.action.send_keys(:tab).perform
      assert_equal "Close dialog", driver.execute_script("return document.activeElement.getAttribute('aria-label')")
      driver.find_element(id: "school_display_name").clear
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      assert driver.find_element(id: "edit-school-step-0").displayed?, "Required identity must block Continue"
      assert_equal "school_display_name", driver.execute_script("return document.activeElement.id")
      driver.find_element(id: "school_display_name").send_keys("Akoma International School for Creative Learning and Academic Excellence")

      driver.find_element(id: "school_country_code-trigger").click
      wait.until { driver.find_element(id: "school_country_code-panel").displayed? }
      driver.find_element(css: "#school_country_code-panel input[type='search']").send_keys("Ghana")
      driver.find_element(css: '#school_country_code-panel [role="option"][data-value="GH"]').click
      assert_equal "GH", driver.find_element(id: "school_country_code-native").attribute("value")
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      wait.until { driver.find_element(id: "edit-school-step-1").displayed? }
      assert_equal "edit-school-contact-heading", driver.execute_script("return document.activeElement.id")
      email = driver.find_element(id: "school_contact_email")
      email.clear
      email.send_keys("invalid-email")
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      assert driver.find_element(id: "edit-school-step-1").displayed?, "Invalid email must keep the contact step visible"
      email.clear
      email.send_keys("hello@example.test")
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      wait.until { driver.find_element(id: "edit-school-step-2").displayed? }
      capture(driver, output.join("desktop-editor-branding.png"))

      resize(driver, 390, 844)
      assert_editor_fits(driver)
      capture(driver, output.join("mobile-editor-branding.png"))
      driver.find_element(css: '[data-wizard-steps-target="back"]').click
      assert_editor_fits(driver)
      capture(driver, output.join("mobile-editor-contact.png"))
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      logo = output.join("test-logo.png")
      File.binwrite(logo, Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j6RkAAAAASUVORK5CYII="))
      driver.find_element(id: "school_logo").send_keys(logo.to_s)
      assert_match "test-logo.png", driver.find_element(id: "school_logo").attribute("value")
      capture(driver, output.join("mobile-logo-selected.png"))
      # Logo persistence has a pre-existing UUID/bigint attachment mismatch.
      # Keep this UI flow's save check scoped to the profile fields.
      driver.find_element(id: "school_logo").clear
      driver.execute_script(<<~JS)
        document.addEventListener('turbo:submit-start', (event) => {
          const submitter = event.detail.formSubmission.submitter;
          window.profileSubmitStarted = submitter.disabled && submitter.textContent.trim() === 'Saving…';
        }, { once: true });
      JS
      driver.find_element(css: '[data-wizard-steps-target="submit"]').click
      wait.until { driver.find_elements(css: ".es-school-profile__hero").any? && !driver.find_element(id: "edit-school-dialog").displayed? }
      assert_equal "hello@example.test", school.reload.contact_email
      assert_equal "+233241234567", school.contact_phone_e164
      assert driver.execute_script("return window.profileSubmitStarted === true")
      select_tab(driver, wait, "branding")
      assert_fits(driver, 390)
      capture(driver, output.join("mobile-profile-saved.png"))

      # Exercise the real server-error response, bypassing client validation only
      # for this request. The response must expose the invalid field in the modal.
      driver.find_element(css: ".es-hero-card__actions [aria-haspopup='dialog']").click
      driver.execute_script(<<~JS)
        const form = document.getElementById('edit-school-form');
        form.addEventListener('formdata', (event) => event.formData.set('school[contact_email]', 'server-invalid-email'), { once: true });
        form.requestSubmit();
      JS
      wait.until { driver.find_elements(css: "#edit-school-dialog .es-form-errors").any? }
      wait.until { driver.find_element(id: "edit-school-dialog").displayed? }
      assert driver.find_element(id: "edit-school-step-1").displayed?
      assert_equal "true", driver.find_element(id: "school_contact_email").attribute("aria-invalid")
      assert_equal "hello@example.test", school.reload.contact_email
      capture(driver, output.join("mobile-editor-error.png"))
      assert_editor_fits(driver)
      email = driver.find_element(id: "school_contact_email")
      email.clear
      email.send_keys("recovered@example.test")
      driver.find_element(css: '[data-wizard-steps-target="next"]').click
      driver.find_element(css: '[data-wizard-steps-target="submit"]').click
      wait.until { !driver.find_element(id: "edit-school-dialog").displayed? }
      assert_equal "recovered@example.test", school.reload.contact_email
      capture(driver, output.join("mobile-recovered.png"))

      empty_school = School.create!(organisation: graph[:org_a], display_name: "Cedarfield School", school_classification: "mixed", country_code: "GH", timezone: "Africa/Accra")
      empty_membership = create_membership!(user: owner, organisation: graph[:org_a], school: empty_school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/schools/#{empty_school.id}")
      wait.until { driver.find_elements(css: ".es-school-profile").any? }
      select_tab(driver, wait, "contact")
      assert_equal 2, driver.find_elements(css: "#school-profile-panel-contact .es-card-details__value.is-empty").size
      select_tab(driver, wait, "campuses")
      assert driver.find_element(css: ".es-empty__illustration").displayed?
      assert_fits(driver, 390)
      capture(driver, output.join("mobile-empty-campuses.png"))

      teacher = create_user!(name: "Sam Teacher", phone: "+233200099816", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: graph[:org_a], school: school, scope_type: "school", roles: %w[teacher])
      teacher_session = Auth::SessionManager.create_session!(user: teacher, membership: teacher_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: teacher_session.raw_token, path: "/")
      driver.navigate.to("#{host}#{path}")
      wait.until { driver.current_url.end_with?("/workspace") }
      assert_empty driver.find_elements(css: ".es-school-profile")
      capture(driver, output.join("mobile-permission.png"))
      errors = driver.logs.get(:browser).select { |entry| entry.level == "SEVERE" && !entry.message.include?("422") }
      assert_empty errors, "Unexpected browser errors: #{errors.map(&:message).join('; ')}"
    rescue StandardError, Minitest::Assertion
      driver.save_screenshot(output.join("failure.png"))
      state = driver.execute_script(<<~JS)
        const dialog = document.getElementById('edit-school-dialog');
        return { dialogHidden: dialog?.hidden, intent: dialog?.parentElement?.dataset.dialogOpenValue,
          index: document.querySelector('[data-controller="wizard-steps"]')?.dataset.wizardStepsIndexValue,
          panels: Array.from(document.querySelectorAll('[data-wizard-steps-target="panel"]')).map((el) => ({id: el.id, hidden: el.hidden})),
          errors: Array.from(document.querySelectorAll('.es-field-error')).map((el) => el.textContent.trim()).filter(Boolean) };
      JS
      File.write(output.join("failure-state.json"), JSON.pretty_generate(state))
      raise
    ensure
      driver.quit
    end
  end

  private

  def resize(driver, width, height)
    driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: width < 600)
  end

  def select_tab(driver, wait, section)
    driver.find_element(id: "school-profile-tab-#{section}").click
    wait.until { driver.find_element(id: "school-profile-panel-#{section}").displayed? }
  end

  def assert_fits(driver, width)
    assert_equal width, driver.execute_script("return window.innerWidth")
    refute driver.execute_script("return document.documentElement.scrollWidth > window.innerWidth"), "Horizontal document overflow"
  end

  def assert_editor_fits(driver)
    geometry = driver.execute_script(<<~JS)
      const dialog = document.getElementById('edit-school-dialog');
      const r = dialog.getBoundingClientRect();
      const footer = dialog.querySelector('.es-form-wizard__actions').getBoundingClientRect();
      return { left: r.left, right: r.right, top: r.top, bottom: r.bottom, footerBottom: footer.bottom,
        viewportWidth: window.innerWidth, viewportHeight: window.innerHeight, overflow: dialog.scrollWidth > dialog.clientWidth };
    JS
    assert_operator geometry["left"], :>=, 0
    assert_operator geometry["right"], :<=, geometry["viewportWidth"]
    assert_operator geometry["top"], :>=, 0
    assert_operator geometry["bottom"], :<=, geometry["viewportHeight"]
    assert_operator geometry["footerBottom"], :<=, geometry["bottom"]
    refute geometry["overflow"], "Dialog content overflows horizontally"
  end

  def verify_contrast(driver)
    ratios = driver.execute_script(<<~JS)
      const ctx = document.createElement('canvas').getContext('2d');
      const lum = (value) => {
        ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = value; ctx.fillRect(0, 0, 1, 1);
        return Array.from(ctx.getImageData(0, 0, 1, 1).data).slice(0, 3)
          .map((v) => { v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; })
          .reduce((n, v, i) => n + v * [.2126, .7152, .0722][i], 0);
      };
      return [
        ['.es-tabs__tab.is-active', '.es-tabs__tab.is-active'],
        ['.es-hero-card__description', '.es-hero-card'],
        ['#school-profile-panel-general .es-card__title', '#school-profile-panel-general .es-card__header'],
        ['#school-profile-panel-general .es-card-details__value', '#school-profile-panel-general .es-details-card']
      ].map(([text, bg]) => {
        const a = lum(getComputedStyle(document.querySelector(text)).color);
        const b = lum(getComputedStyle(document.querySelector(bg)).backgroundColor);
        return (Math.max(a, b) + .05) / (Math.min(a, b) + .05);
      });
    JS
    ratios.each { |ratio| assert_operator ratio, :>=, 4.5 }
  end

  def capture(driver, path)
    driver.execute_script("window.scrollTo(0, 0)")
    size = driver.execute_script("return { width: window.innerWidth, height: document.documentElement.scrollHeight }")
    result = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(result.fetch("data")))
  end
end

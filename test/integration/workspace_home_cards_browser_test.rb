# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceHomeCardsBrowserTest < ActiveSupport::TestCase
  test "reusable home cards fit desktop tablet and phone with real scoped records" do
    graph = build_org_graph!
    school = graph[:school_a1]
    school.update!(display_name: "Akoma International School", contact_email: "office@example.test", solution_interests: %w[finance timetable])
    owner = create_user!(name: "Alex School Owner", phone: "+233200099813", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Student.create!(organisation: graph[:org_a], school: school, given_name: "Ama", family_name: "Learner", status: "active")
    StaffMember.create!(organisation: graph[:org_a], school: school, display_name: "Kofi Teacher", staff_category: "teacher", employment_status: "active")
    year = AcademicYear.create!(organisation: graph[:org_a], school: school, name: "2026 / 2027", starts_on: Date.new(2026, 9, 1), ends_on: Date.new(2027, 7, 31), status: "active")
    AcademicPeriod.create!(organisation: graph[:org_a], school: school, academic_year: year, name: "First term", starts_on: year.starts_on, ends_on: Date.new(2026, 12, 18), period_kind: "term", position: 1, status: "current")
    level = EducationLevel.create!(organisation: graph[:org_a], school: school, country_code: "GH", key: "p1", name: "Primary 1", band: "primary", position: 1, status: "active")
    ClassSection.create!(organisation: graph[:org_a], school: school, campus: graph[:campus_a1_main], academic_year: year, education_level: level, name: "Primary 1 A", status: "active")
    %w[students.register staff_members.create academic_years.create].each_with_index do |action, index|
      AuditEvent.create!(organisation: graph[:org_a], school: school, actor: owner, action: action, resource_type: "School", occurred_at: index.minutes.ago, outcome: "success")
    end

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/card-family-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace")
      wait.until { driver.find_elements(css: ".es-home").any? }
      driver.execute_async_script("document.fonts.ready.then(arguments[0])")
      assert_equal 4, driver.find_elements(css: ".es-metric-card").size
      assert_equal 2, driver.find_elements(css: ".es-resource-card").size
      assert_equal 3, driver.find_elements(css: ".es-card-feed__item").size
      assert_equal "3", driver.find_element(css: '.es-home__academic [role="progressbar"]').attribute("aria-valuenow")
      assert_equal "2", driver.find_element(css: '.es-home__essential [role="progressbar"]').attribute("aria-valuenow")
      assert driver.find_element(css: ".es-hero-card__art").displayed?

      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |name, dimensions|
        width, height = dimensions
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: width < 600)
        wait.until { driver.execute_script("return window.innerWidth") == width }
        assert_fits_viewport(driver, width)
        verify_visual_contract(driver) if name == :desktop
        save_full_screenshot(driver, output.join("#{name}.png"))
      end

      driver.execute_script("document.querySelector('.es-metric-card').focus()")
      driver.action.send_keys(:tab).perform
      assert driver.execute_script("return document.activeElement.matches('.es-metric-card:focus-visible')")
      assert_equal "solid", driver.execute_script("return getComputedStyle(document.activeElement).outlineStyle")
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
      assert driver.execute_script("return matchMedia('(prefers-reduced-motion: reduce)').matches")
      assert driver.execute_script("return getComputedStyle(document.querySelector('.es-action-tile')).transitionDuration.split(',').every((v) => parseFloat(v) === 0)")
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [])

      metric = driver.find_element(css: '.es-metric-card[href="/workspace/students"]')
      metric.click
      wait.until { driver.current_url.end_with?("/workspace/students") }
      driver.navigate.back
      wait.until { driver.find_elements(css: ".es-home").any? }

      empty_school = graph[:school_a2]
      empty_school.update!(display_name: "Cedarfield School")
      empty_membership = create_membership!(user: owner, organisation: graph[:org_a], school: empty_school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 1440, height: 1000, deviceScaleFactor: 1, mobile: false)
      driver.navigate.to("#{host}/workspace")
      wait.until { driver.find_element(css: ".es-hero-card__context").text.include?("Cedarfield") }
      assert_equal "0", driver.find_element(css: '.es-metric-card[href="/workspace/students"] .es-metric-card__value').text
      assert_empty driver.find_elements(css: ".es-resource-card")
      assert_empty driver.find_elements(css: ".es-details-card")
      assert_fits_viewport(driver, 1440)
      save_full_screenshot(driver, output.join("empty.png"))

      teacher = create_user!(name: "Sam Teacher", phone: "+233200099814", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: graph[:org_a], school: school, scope_type: "school", roles: %w[teacher])
      teacher_session = Auth::SessionManager.create_session!(user: teacher, membership: teacher_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: teacher_session.raw_token, path: "/")
      school.update!(display_name: "Akoma International School for Creative Learning and Academic Excellence")
      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
      driver.navigate.to("#{host}/workspace")
      wait.until { driver.find_element(css: ".es-hero-card__title").text.include?("Sam") }
      assert_empty driver.find_elements(css: ".es-home__academic")
      assert_empty driver.find_elements(css: '.es-action-tile[href="/workspace/students/register"]')
      save_full_screenshot(driver, output.join("permission.png"))
      assert_fits_viewport(driver, 390)
      errors = driver.logs.get(:browser).select { |entry| entry.level == "SEVERE" }
      assert_empty errors, "Unexpected browser errors: #{errors.map(&:message).join('; ')}"
    rescue StandardError
      driver.save_screenshot(output.join("failure.png"))
      raise
    ensure
      driver.quit
    end
  end

  private

  def verify_visual_contract(driver)
    styles = driver.execute_script(<<~JS)
      const cards = Array.from(document.querySelectorAll('.es-metric-card'));
      return {
        colours: cards.map((el) => getComputedStyle(el).backgroundColor),
        motifs: cards.map((el) => getComputedStyle(el, '::after').backgroundImage)
      };
    JS
    assert_equal 4, styles.fetch("colours").uniq.size, "Metric presets should be related but visually distinct"
    assert_equal 4, styles.fetch("motifs").uniq.size, "Metric motifs should vary without adding charts"
    contrast = driver.execute_script(<<~JS)
      const ctx = document.createElement('canvas').getContext('2d');
      const rgb = (value) => { ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = value; ctx.fillRect(0, 0, 1, 1); return Array.from(ctx.getImageData(0, 0, 1, 1).data).slice(0, 3); };
      const lum = (colour) => rgb(colour).map((v) => { v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; }).reduce((n, v, i) => n + v * [.2126, .7152, .0722][i], 0);
      return [
        ['.es-home__actions .es-card__title', '.es-home__actions > .es-card__header'],
        ['.es-home__actions .es-card__description', '.es-home__actions > .es-card__header'],
        ['.es-metric-card__label', '.es-metric-card'],
        ['.es-hero-card__description', '.es-hero-card']
      ].map(([text, bg]) => {
        const a = lum(getComputedStyle(document.querySelector(text)).color);
        const b = lum(getComputedStyle(document.querySelector(bg)).backgroundColor);
        return (Math.max(a, b) + .05) / (Math.min(a, b) + .05);
      });
    JS
    contrast.each { |ratio| assert_operator ratio, :>=, 4.5, "Card text must remain readable against its family colour" }
  end

  def assert_fits_viewport(driver, width)
    actual_width = driver.execute_script("return window.innerWidth")
    overflow = if actual_width != width
      driver.execute_script(<<~JS)
        return Array.from(document.querySelectorAll('body *')).map((el) => {
          const r = el.getBoundingClientRect();
          return { tag: el.tagName, cls: String(el.className), x: r.x, width: r.width, right: r.right };
        }).filter((r) => r.width > 0 && r.right > #{width + 1}).sort((a,b) => b.right - a.right).slice(0,12);
      JS
    end
    assert_equal width, actual_width, "Overflowing elements: #{overflow.inspect}"
    refute driver.execute_script("return document.documentElement.scrollWidth > window.innerWidth"), "Horizontal overflow at #{width}px"
    offscreen = driver.execute_script(<<~JS)
      return Array.from(document.querySelectorAll('.es-home .es-card')).filter((el) => {
        const r = el.getBoundingClientRect();
        return r.width > 0 && (r.left < -1 || r.right > window.innerWidth + 1);
      }).length;
    JS
    assert_equal 0, offscreen, "A card escapes the viewport at #{width}px"
  end

  def save_full_screenshot(driver, path)
    size = driver.execute_script("return { width: window.innerWidth, height: document.documentElement.scrollHeight }")
    result = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(result.fetch("data")))
  end
end

# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceStaffProfileBrowserTest < ActiveSupport::TestCase
  test "staff profile dialogs and separate access flows remain responsive" do
    graph = build_org_graph!
    school, organisation, campus = graph.values_at(:school_a1, :org_a, :campus_a1_main)
    owner = create_user!(name: "Staff Profile Owner", phone: "+233200099901", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    staff = StaffMember.create!(organisation: organisation, school: school, campus: campus, display_name: "Nana Akosua Mensah", given_name: "Nana Akosua", family_name: "Mensah", employee_code: "T-204", staff_category: "teacher", employment_status: "active", contact_phone_e164: "+233200099902", contact_email: "nana.akosua@example.test", notes: "Coordinates literacy activities.\nSupports the school reading programme.")
    year = AcademicYear.create!(organisation: organisation, school: school, name: "2026/2027", starts_on: "2026-09-01", ends_on: "2027-07-31", status: "active")
    level = Institutions::EducationLevelConfigurator.new(school: school).activate!(selected_keys: %w[p1]).first
    sections = %w[A B].map { |stream| ClassSection.create!(organisation: organisation, school: school, campus: campus, academic_year: year, education_level: level, name: "Primary 1 #{stream}", status: "active") }
    subject = Subject.create!(organisation: organisation, school: school, name: "Mathematics", status: "active")
    SubjectOffering.create!(organisation: organisation, school: school, academic_year: year, education_level: level, subject: subject, status: "active")
    Academics::TeachingAssigner.new(organisation: organisation, school: school).assign!(staff_member: staff, academic_year: year, class_section: sections.first, subject: subject)
    old_adapter = ENV["COMMUNICATIONS_SMS_ADAPTER"]
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway.reset_adapter!
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/staff-profile-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    path = "#{host}/workspace/staff_members/#{staff.id}"
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        driver.navigate.to(path)
        assert_fits(driver, dimensions[0])
        capture(driver, output.join("#{viewport}-profile.png"))
        %w[edit-staff-dialog staff-assign-dialog staff-invite-dialog].each do |id|
          open_dialog(driver, wait, id)
          assert_dialog_fits(driver, id)
          driver.action.send_keys(:tab).perform
          assert driver.execute_script("return document.getElementById(arguments[0]).contains(document.activeElement)", id)
          driver.action.key_down(:shift).send_keys(:tab).key_up(:shift).perform
          capture(driver, output.join("#{viewport}-#{id}.png"))
          if id == "edit-staff-dialog"
            [ 1, 2 ].each do |step|
              driver.find_element(css: '#edit-staff-dialog [data-wizard-steps-index-param="'+step.to_s+'"]').click
              assert_dialog_fits(driver, id)
              capture(driver, output.join("#{viewport}-edit-step-#{step}.png"))
            end
          end
          driver.action.send_keys(:escape).perform
          assert_equal id, driver.switch_to.active_element.attribute("aria-controls")
        end
      end
      driver.navigate.to("#{path}/edit")
      assert_fits(driver, 390)
      capture(driver, output.join("mobile-standalone-edit.png"))
      driver.navigate.to(path)
      open_dialog(driver, wait, "edit-staff-dialog")
      driver.find_element(css: '#edit-staff-dialog [data-wizard-steps-index-param="2"]').click
      driver.execute_script("document.querySelector('#edit-staff-dialog form').addEventListener('formdata', e => e.formData.set('staff_member[display_name]', ''), {once:true})")
      driver.execute_cdp("Network.enable")
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 800, downloadThroughput: -1, uploadThroughput: -1)
      driver.find_element(css: '#edit-staff-dialog button[type="submit"]').click
      wait.until { !driver.find_element(css: '#edit-staff-dialog button[type="submit"]').enabled? }
      assert_equal "Saving…", driver.find_element(css: '#edit-staff-dialog button[type="submit"]').text
      capture(driver, output.join("mobile-saving.png"))
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
      wait.until { driver.find_elements(css: "#edit-staff-dialog .es-form-errors").any? }
      assert_equal "Nana Akosua Mensah", driver.find_element(css: "main h1").text
      capture(driver, output.join("mobile-edit-error.png"))
      driver.find_element(id: "staff_member_display_name").send_keys("Akosua Mensah Owusu")
      driver.find_element(css: '#edit-staff-dialog [data-wizard-steps-index-param="2"]').click
      driver.find_element(css: '#edit-staff-dialog button[type="submit"]').click
      wait.until { driver.find_element(css: "main h1").text == "Akosua Mensah Owusu" }
      assert_equal "Akosua Mensah Owusu", staff.reload.display_name
      capture(driver, output.join("mobile-edited-profile.png"))

      open_dialog(driver, wait, "staff-assign-dialog")
      assert_no_difference "TeachingAssignment.count" do
        driver.find_element(css: '#staff-assign-dialog [type="submit"]').click
        wait.until { driver.find_elements(css: "#staff-assign-dialog .es-form-errors").any? }
      end
      capture(driver, output.join("mobile-assignment-error.png"))
      choose(driver, wait, "staff_assignment_class", sections.last.id)
      choose(driver, wait, "staff_assignment_subject", subject.id)
      assert_difference "TeachingAssignment.count", 1 do
        driver.find_element(css: '#staff-assign-dialog [type="submit"]').click
        wait.until { !driver.find_element(id: "staff-assign-dialog").displayed? }
      end
      assert_equal 2, driver.find_elements(css: ".es-academic-card").size
      capture(driver, output.join("mobile-assignment-saved.png"))

      open_dialog(driver, wait, "staff-invite-dialog")
      driver.execute_script("document.querySelector('#staff-invite-dialog form').addEventListener('formdata', e => e.formData.set('phone', 'invalid'), {once:true})")
      assert_no_difference "Invitation.count" do
        driver.find_element(css: '#staff-invite-dialog [type="submit"]').click
        wait.until { driver.find_elements(css: "#staff-invite-dialog .es-form-errors").any? }
      end
      capture(driver, output.join("mobile-invitation-error.png"))
      assert_difference "Invitation.count", 1 do
        driver.find_element(css: '#staff-invite-dialog [type="submit"]').click
        wait.until { driver.current_url.end_with?("/workspace/invitations") }
      end
      assert_equal "simulated", CommunicationDelivery.order(:created_at).last.status
      assert_equal staff.id, Invitation.order(:created_at).last.target_staff_member_id
      driver.navigate.to(path)
      assert_match(/Invitation pending/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-invitation-pending.png"))

      support = StaffMember.create!(organisation: organisation, school: school, display_name: "Christopher Administration Coordinator With A Long Name", staff_category: "support", employment_status: "inactive")
      driver.navigate.to("#{host}/workspace/staff_members/#{support.id}")
      assert_fits(driver, 390)
      assert_match(/Phone not added/, driver.find_element(css: "main").text)
      assert_match(/No notes added/, driver.find_element(css: "main").text)
      assert_empty driver.find_elements(css: '[aria-controls="staff-assign-dialog"]')
      capture(driver, output.join("mobile-empty-profile.png"))
      support.update!(user: owner)
      driver.navigate.refresh
      assert_match(/Account linked/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-linked-account.png"))

      teacher = create_user!(name: "Restricted Teacher", phone: "+233200099903", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: organisation, school: school, scope_type: "school", roles: %w[teacher])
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
      old_adapter ? ENV["COMMUNICATIONS_SMS_ADAPTER"] = old_adapter : ENV.delete("COMMUNICATIONS_SMS_ADAPTER")
      Communications::SmsGateway.reset_adapter!
    end
  end

  private

  def assert_fits(driver, width)
    assert_equal width, driver.execute_script("return innerWidth")
    refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
    assert_equal 1, driver.find_elements(css: "main h1").size
  end

  def open_dialog(driver, wait, id)
    trigger = driver.find_element(css: "[aria-controls='#{id}']")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: id).displayed? }
  end

  def choose(driver, wait, id, value)
    trigger = driver.find_element(id: "#{id}-trigger")
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: "#{id}-panel").displayed? }
    driver.find_element(css: "##{id}-panel [data-value='#{value}']").click
  end

  def assert_dialog_fits(driver, id)
    bounds = driver.execute_script("const d=document.getElementById(arguments[0]),r=d.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom,overflow:d.scrollWidth>d.clientWidth}", id)
    assert_operator bounds["left"], :>=, 0
    assert_operator bounds["right"], :<=, bounds["width"]
    assert_operator bounds["top"], :>=, 0
    assert_operator bounds["bottom"], :<=, bounds["height"]
    assert_operator bounds["footer"], :<=, bounds["height"]
    refute bounds["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all([document.fonts.ready,...Array.from(document.images).map(i=>i.decode().catch(()=>{}))]).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.find_elements(css: ".es-dialog:not([hidden])").any?
      driver.save_screenshot(path)
    else
      size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
      shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
      File.binwrite(path, Base64.decode64(shot.fetch("data")))
    end
  end
end

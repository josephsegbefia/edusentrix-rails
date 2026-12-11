# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceAccessRefreshBrowserTest < ActiveSupport::TestCase
  test "team invitations and solutions keep consistent responsive accessible flows" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    owner = create_user!(name: "Zoe Workspace Owner", phone: "+233200099841", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    25.times do |index|
      user = create_user!(name: "Avery School Operations Teammate #{format('%02d', index)}", phone: "+23320#{format('%07d', 100000 + index)}", phone_verified_at: Time.current)
      create_membership!(user: user, organisation: organisation, school: school, scope_type: "school", roles: index.even? ? %w[teacher] : [])
    end
    30.times do |index|
      status = %w[pending accepted expired revoked][index % 4]
      Invitation.create!(organisation: organisation, school: school, scope_type: "school", invited_by: owner, destination_e164: "+233200099842", role_key: index.even? ? "teacher" : "bursar", token_digest: SecureRandom.hex(32), status: status, expires_at: status == "expired" ? 1.day.ago : 7.days.from_now)
    end
    school.update!(solution_interests: %w[finance])
    entitle!(organisation: organisation, school: school, solution_key: "finance")
    previous_adapter = ENV["COMMUNICATIONS_SMS_ADAPTER"]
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
    output = Rails.root.join("tmp/team-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        %w[team invitations solutions].each do |page|
          driver.navigate.to("#{host}/workspace/#{page}?page=999")
          wait.until { driver.find_elements(css: "main h1").size == 1 }
          assert_fits(driver, dimensions[0])
          assert_equal "0s", driver.execute_script("return getComputedStyle(document.querySelector('.es-hero-card')).transitionDuration")
          capture(driver, output.join("#{viewport}-#{page}.png"))
          if page != "invitations"
            driver.navigate.to("#{host}/workspace/#{page}?view=table&page=999")
            assert_fits(driver, dimensions[0])
            assert_match(/directory|catalogue/, driver.find_element(css: "table caption").attribute("textContent"))
            capture(driver, output.join("#{viewport}-#{page}-table.png"))
          end
          if page != "solutions"
            open_dialog(driver, wait)
            assert_dialog_fits(driver)
            driver.action.send_keys(:tab).perform
            assert driver.execute_script("return document.getElementById('invite-teammate-dialog').contains(document.activeElement)")
            driver.action.key_down(:shift).send_keys(:tab).key_up(:shift).perform
            capture(driver, output.join("#{viewport}-#{page}-invite.png"))
            driver.action.send_keys(:escape).perform
            assert_equal "invite-teammate-dialog", driver.execute_script("return document.activeElement.getAttribute('aria-controls')")
          end
        end
        driver.navigate.to("#{host}/workspace/team/members/#{membership.id}")
        assert_fits(driver, dimensions[0])
        assert driver.find_element(css: ".es-permission-list").displayed?
        capture(driver, output.join("#{viewport}-member.png"))
        driver.navigate.to("#{host}/workspace/solutions/finance")
        assert_fits(driver, dimensions[0])
        capture(driver, output.join("#{viewport}-solution-detail.png"))
        driver.navigate.to("#{host}/workspace/invitations/new")
        assert_fits(driver, dimensions[0])
        capture(driver, output.join("#{viewport}-invitation-form.png"))
      end

      driver.navigate.to("#{host}/workspace/invitations")
      open_dialog(driver, wait)
      driver.find_element(id: "phone-national").send_keys("0200099843")
      driver.find_element(id: "invitation_role-trigger").click
      wait.until { driver.find_element(id: "invitation_role-panel").displayed? }
      driver.find_element(css: '#invitation_role-panel [data-value="teacher"]').click
      driver.execute_script("document.querySelector('#invite-teammate-dialog form').addEventListener('formdata', e => e.formData.set('phone', 'invalid'), {once:true})")
      assert_no_difference "Invitation.count" do
        driver.find_element(css: '#invite-teammate-dialog button[type="submit"]').click
        wait.until { driver.find_elements(css: ".es-form-errors").any? }
      end
      assert_dialog_fits(driver)
      capture(driver, output.join("mobile-invitation-error.png"))
      assert_equal "teacher", driver.find_element(css: 'select[name="role_key"]').attribute("value")
      driver.execute_cdp("Network.enable")
      driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 1000, downloadThroughput: -1, uploadThroughput: -1)
      assert_difference "Invitation.count", 1 do
        busy = driver.execute_cdp("Runtime.evaluate", expression: "(() => { const form=document.querySelector('#invite-teammate-dialog form'); form.requestSubmit(); const button=form.querySelector('button[type=submit]'); return button.disabled && button.textContent === 'Preparing…'; })()")
        assert busy.fetch("result").fetch("value")
        File.write(output.join("submission-state.json"), { busy_label_and_disabled: busy.fetch("result").fetch("value") }.to_json)
        driver.execute_cdp("Network.emulateNetworkConditions", offline: false, latency: 0, downloadThroughput: -1, uploadThroughput: -1)
        wait.until { driver.find_elements(css: "main h1").any? { |element| element.text == "Invitation prepared" } }
      end
      assert_nil Invitation.order(:created_at).last.campus_id
      assert_equal "simulated", CommunicationDelivery.order(:created_at).last.status
      capture(driver, output.join("mobile-invitation-created.png"))

      driver.navigate.to("#{host}/workspace/solutions/timetable")
      assert_no_difference "SolutionEntitlement.count" do
        driver.find_element(css: 'form[action$="toggle_interest"] button').click
        wait.until { school.reload.solution_interests.include?("timetable") }
        wait.until do
          begin
            driver.find_element(css: "main").text.include?("Remove interest")
          rescue Selenium::WebDriver::Error::StaleElementReferenceError
            false
          end
        end
      end
      assert driver.find_element(css: "main").text.include?("Remove interest")
      capture(driver, output.join("mobile-interest-saved.png"))

      %w[team invitations solutions].each do |page|
        driver.navigate.to("#{host}/workspace/#{page}?q=NoMatchingRecord")
        assert_fits(driver, 390)
        assert driver.find_element(css: "main img").displayed?
        capture(driver, output.join("mobile-empty-#{page}.png"))
      end
      driver.navigate.to("#{host}/workspace/team?tab=suspended")
      assert driver.find_element(css: "main").text.include?("No members in this view")
      driver.navigate.to("#{host}/workspace/invitations?tab=pending")
      assert driver.find_elements(css: ".es-invitation-card").all? { |card| card.attribute("data-invitation-status") == "pending" }
      driver.navigate.to("#{host}/workspace/solutions?tab=interested")
      assert_equal 2, driver.find_elements(css: ".es-catalogue-card").size

      empty_membership = create_membership!(user: owner, organisation: organisation, school: graph[:school_a2], scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/invitations")
      assert_match(/No invitations yet/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-no-invitations.png"))

      restricted = create_user!(name: "Casey Teacher", phone: "+233200099844", phone_verified_at: Time.current)
      restricted_membership = create_membership!(user: restricted, organisation: organisation, school: school, scope_type: "school", roles: %w[teacher])
      restricted_session = Auth::SessionManager.create_session!(user: restricted, membership: restricted_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: restricted_session.raw_token, path: "/")
      %w[team invitations solutions].each do |page|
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
      previous_adapter ? ENV["COMMUNICATIONS_SMS_ADAPTER"] = previous_adapter : ENV.delete("COMMUNICATIONS_SMS_ADAPTER")
      Communications::SmsGateway.reset_adapter!
    end
  end

  private

  def assert_fits(driver, width)
    assert_equal width, driver.execute_script("return innerWidth")
    refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth")
    assert_equal 1, driver.find_elements(css: "main h1").size
  end

  def open_dialog(driver, wait)
    trigger = driver.find_element(css: '[aria-controls="invite-teammate-dialog"]')
    driver.execute_script("arguments[0].scrollIntoView({block:'center'})", trigger)
    trigger.click
    wait.until { driver.find_element(id: "invite-teammate-dialog").displayed? }
  end

  def assert_dialog_fits(driver)
    rect = driver.execute_script("const d=document.getElementById('invite-teammate-dialog'),r=d.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,overflow:d.scrollWidth>d.clientWidth,footer:d.querySelector('.es-form-wizard__actions').getBoundingClientRect().bottom}")
    assert_operator rect["left"], :>=, 0
    assert_operator rect["right"], :<=, rect["width"]
    assert_operator rect["top"], :>=, 0
    assert_operator rect["bottom"], :<=, rect["height"]
    assert_operator rect["footer"], :<=, rect["height"]
    refute rect["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all([document.fonts.ready,...Array.from(document.images).map(i=>i.decode().catch(()=>{}))]).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.execute_script("return !!document.querySelector('.es-dialog:not([hidden])')")
      driver.save_screenshot(path)
    else
      size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
      shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
      File.binwrite(path, Base64.decode64(shot.fetch("data")))
    end
  end
end

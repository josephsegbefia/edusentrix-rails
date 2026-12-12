# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceUpdatesRefreshBrowserTest < ActiveSupport::TestCase
  test "updates tasks and account controls work across desktop tablet and phone" do
    graph = build_org_graph!
    organisation, school = graph.values_at(:org_a, :school_a1)
    owner = create_user!(name: "Alexandra School Operations Owner", phone: "+233200099861", email: "alexandra.operations@example.test", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)
    27.times do |index|
      Notification.create!(recipient: owner, organisation: organisation, school: school, category: index.even? ? "admissions" : "system", title: "Student application review update #{index}", body: "A school update with useful context for your next step. Longer notification content wraps cleanly on a phone without hiding the actions.", read_at: index.even? ? nil : Time.current, created_at: index < 10 ? 2.days.ago : Time.current)
    end
    tasks = 26.times.map do |index|
      status = BackgroundTask::STATUSES[index % 5]
      measured = status.in?(%w[running completed]) && index.even?
      BackgroundTask.create!(actor: owner, organisation: organisation, school: school, task_type: "student.records.import.#{index}", queue_name: "default", status: status, queued_at: Time.current, started_at: status == "queued" ? nil : Time.current, progress_measurable: measured, progress_percent: measured ? (status == "completed" ? 100 : 45) : nil, progress_stage: status == "running" ? "Checking student records" : nil, error_message: status == "failed" ? "A required column was missing from the file. Review the source file before starting another import." : nil, result_payload: status == "completed" ? { processed: 18, skipped: 2 } : {})
    end
    running = tasks.find { |task| task.status == "running" && task.progress_measurable? }
    failed = tasks.find { |task| task.status == "failed" }
    completed = tasks.find { |task| task.status == "completed" }
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/updates-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: dimensions[0], height: dimensions[1], deviceScaleFactor: 1, mobile: dimensions[0] < 600)
        driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
        %w[notifications tasks].each do |page|
          driver.navigate.to("#{host}/workspace/#{page}?page=999")
          assert_fits(driver, dimensions[0])
          assert driver.find_element(css: ".es-pagination").displayed?
          capture(driver, output.join("#{viewport}-#{page}.png"))
          trigger = driver.find_element(id: "workspace-account-trigger")
          trigger.send_keys(:arrow_down)
          wait.until { driver.find_element(id: "workspace-account-menu").displayed? }
          assert_menu_fits(driver)
          assert_equal "Notifications", driver.switch_to.active_element.text.lines.first.strip
          driver.action.send_keys(:end).perform
          assert_equal "Sign out", driver.switch_to.active_element.text
          driver.action.send_keys(:home).perform
          assert_match(/Notifications/, driver.switch_to.active_element.text)
          capture(driver, output.join("#{viewport}-account-menu.png"))
          driver.action.send_keys(:escape).perform
          assert_equal "workspace-account-trigger", driver.switch_to.active_element.attribute("id")
          trigger.click
          driver.find_element(css: ".es-app-context__value").click
          refute driver.find_element(id: "workspace-account-menu").displayed?
          if page == "tasks"
            driver.navigate.to("#{host}/workspace/tasks?view=table&page=999")
            assert_fits(driver, dimensions[0])
            capture(driver, output.join("#{viewport}-tasks-table.png"))
          end
        end
        [ running, failed, completed ].each do |task|
          driver.navigate.to("#{host}/workspace/tasks/#{task.id}")
          assert_fits(driver, dimensions[0])
          capture(driver, output.join("#{viewport}-task-#{task.status}.png"))
        end
      end

      driver.navigate.to("#{host}/workspace/tasks/#{running.id}")
      assert_equal "45", driver.find_element(css: '[role="progressbar"]').attribute("aria-valuenow")
      running.update!(progress_percent: 75)
      driver.find_element(css: '.es-hero-card__actions a[href$="'+running.id+'"]').click
      wait.until { driver.find_element(css: '[role="progressbar"]').attribute("aria-valuenow") == "75" }
      capture(driver, output.join("mobile-task-progress-updated.png"))

      driver.navigate.to("#{host}/workspace/notifications?tab=unread")
      before = Notification.for_recipient(owner).unread.count
      driver.find_element(css: ".es-notification form button").click
      wait.until { Notification.for_recipient(owner).unread.count == before - 1 }
      wait.until { driver.find_elements(css: ".es-auth-flash").any? }
      capture(driver, output.join("mobile-notification-read.png"))
      driver.find_element(css: ".es-hero-card__actions form button").click
      wait.until { Notification.for_recipient(owner).unread.count.zero? }
      wait.until { driver.find_elements(css: ".es-notification").empty? }
      assert_match(/all caught up/, driver.find_element(css: "main").text)
      capture(driver, output.join("mobile-caught-up.png"))

      %w[notifications tasks].each do |page|
        driver.navigate.to("#{host}/workspace/#{page}?q=NoMatchingUpdate")
        assert_fits(driver, 390)
        assert driver.find_element(css: "main img").displayed?
        capture(driver, output.join("mobile-filtered-empty-#{page}.png"))
        driver.find_element(css: '[data-action="directory-chrome#toggleFilters"]').click
        wait.until { driver.find_element(css: '[data-directory-chrome-target="panel"]').displayed? }
        assert_fits(driver, 390)
      end

      empty_owner = create_user!(name: "Christopher Administration Coordinator With A Long Name", email: "christopher.administration.coordinator@example.test", email_verified_at: Time.current)
      empty_membership = create_membership!(user: empty_owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
      empty_session = Auth::SessionManager.create_session!(user: empty_owner, membership: empty_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: empty_session.raw_token, path: "/")
      %w[notifications tasks].each do |page|
        driver.navigate.to("#{host}/workspace/#{page}")
        assert_fits(driver, 390)
        assert driver.find_element(css: "main img").displayed?
        capture(driver, output.join("mobile-empty-#{page}.png"))
      end
      driver.find_element(id: "workspace-account-trigger").click
      assert_menu_fits(driver)
      capture(driver, output.join("mobile-account-email-only.png"))
      driver.action.send_keys(:escape).perform
      driver.find_element(id: "workspace-account-trigger").click
      driver.find_element(css: '#workspace-account-menu a[href$="/notifications"]').click
      wait.until { driver.current_url.end_with?("/workspace/notifications") }

      teacher = create_user!(name: "Taylor Teacher", phone: "+233200099862", phone_verified_at: Time.current)
      teacher_membership = create_membership!(user: teacher, organisation: organisation, school: school, scope_type: "school", roles: %w[teacher])
      teacher_session = Auth::SessionManager.create_session!(user: teacher, membership: teacher_membership)
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: teacher_session.raw_token, path: "/")
      # ED2-07P: teachers receive Core notifications/tasks; billing/people remain denied.
      driver.navigate.to("#{host}/workspace/notifications")
      assert_equal "#{host}/workspace/notifications", driver.current_url
      driver.navigate.to("#{host}/workspace/tasks")
      assert_equal "#{host}/workspace/tasks", driver.current_url
      driver.navigate.to("#{host}/workspace/billing/invoices")
      assert_equal "#{host}/workspace", driver.current_url
      assert_match(/You do not have permission/, driver.find_element(css: "main").text)
      driver.find_element(id: "workspace-account-trigger").click
      assert driver.find_elements(css: '#workspace-account-menu [role="menuitem"]').size >= 2
      capture(driver, output.join("mobile-account-teacher-core.png"))
      driver.find_element(css: '#workspace-account-menu button[type="submit"]').click
      wait.until { driver.current_url == "#{host}/" }
      refute driver.manage.all_cookies.any? { |cookie| cookie[:name] == Auth::SessionManager::COOKIE_NAME }

      errors = driver.logs.get(:browser).select { |entry| entry.level == "SEVERE" }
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

  def assert_menu_fits(driver)
    rect = driver.execute_script("const m=document.getElementById('workspace-account-menu'),r=m.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:innerWidth,height:innerHeight,overflow:m.scrollWidth>m.clientWidth}")
    assert_operator rect["left"], :>=, 0
    assert_operator rect["right"], :<=, rect["width"]
    assert_operator rect["top"], :>=, 0
    assert_operator rect["bottom"], :<=, rect["height"]
    refute rect["overflow"]
  end

  def capture(driver, path)
    driver.execute_async_script("Promise.all([document.fonts.ready,...Array.from(document.images).map(i=>i.decode().catch(()=>{}))]).then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))")
    if driver.find_elements(css: '#workspace-account-trigger[aria-expanded="true"]').any?
      driver.save_screenshot(path)
    else
      size = driver.execute_script("return {width:innerWidth,height:document.documentElement.scrollHeight}")
      shot = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
      File.binwrite(path, Base64.decode64(shot.fetch("data")))
    end
  end
end

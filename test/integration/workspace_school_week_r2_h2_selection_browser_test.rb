# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

# ED2-07S-R2-H2 responsibility separation: Core Daily Schedules no longer
# exposes multi-period selection or structural period combination.
class WorkspaceSchoolWeekR2H2SelectionBrowserTest < ActiveSupport::TestCase
  test "daily editor omits combine controls and shows unallocated interval" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    school.update!(display_name: "R2-H2 Separation School")
    owner = create_user!(name: "R2H2 Separation Owner", phone: "+233241009977", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    auth = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Institutions::EducationLevelSeeder.seed_for_school!(school)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1440,1000")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 40)
    output = Rails.root.join("docs/acceptance/ED2-07S-R2-H2/browser")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")

      driver.navigate.to("#{host}/workspace/school_week/schedules/new")
      wait.until { driver.find_elements(css: "#schedule_name").any? }
      name = driver.find_element(css: "#schedule_name")
      name.clear
      name.send_keys("Primary — Regular school day")

      driver.execute_script(<<~JS)
        const all = document.querySelector('#schedule_all_levels');
        if (all) {
          all.checked = true;
          all.dispatchEvent(new Event('input', { bubbles: true }));
          all.dispatchEvent(new Event('change', { bubbles: true }));
        }
        document.querySelectorAll('input[name="schedule[weekdays][]"]').forEach((input) => {
          input.checked = ['1','2','3','4','5'].includes(String(input.value));
          input.dispatchEvent(new Event('change', { bubbles: true }));
        });
        const structured = document.querySelector('input[name="schedule[approach]"][value="structured"]');
        if (structured) {
          structured.checked = true;
          structured.dispatchEvent(new Event('change', { bubbles: true }));
        }
      JS
      set_named_time(driver, "schedule[teaching_starts_at]", "08:10")
      set_named_time(driver, "schedule[teaching_ends_at]", "14:30")
      lesson = driver.find_elements(css: "#schedule_ordinary_lesson_minutes").first
      if lesson
        lesson.clear
        lesson.send_keys("40")
        driver.execute_script("arguments[0].dispatchEvent(new Event('change', { bubbles: true })); arguments[0].dispatchEvent(new Event('input', { bubbles: true }));", lesson)
      end
      transition = driver.find_elements(css: "#schedule_transition_minutes").first
      if transition
        transition.clear
        transition.send_keys("0")
        driver.execute_script("arguments[0].dispatchEvent(new Event('change', { bubbles: true }));", transition)
      end

      driver.execute_script(<<~JS)
        const root = document.querySelector('[data-controller~="daily-schedule-editor"]');
        const controller = window.Stimulus?.getControllerForElementAndIdentifier?.(root, "daily-schedule-editor");
        controller?.syncDayEnvelope?.();
        controller?.queuePreview?.();
      JS
      wait.until {
        driver.execute_script(<<~JS)
          const root = document.querySelector('[data-controller~="daily-schedule-editor"]');
          const controller = window.Stimulus?.getControllerForElementAndIdentifier?.(root, "daily-schedule-editor");
          controller?.syncSaveButton?.();
          return true;
        JS
        save = driver.find_element(css: '[data-daily-schedule-editor-target="save"]')
        save.attribute("disabled").nil?
      }
      save_btn = driver.find_element(css: '[data-daily-schedule-editor-target="save"]')
      driver.execute_script("const form = arguments[0].closest('form'); form?.submit();", save_btn)
      wait.until { driver.current_url.include?("/routines/") && driver.current_url.include?("/edit") }
      wait.until {
        driver.find_elements(css: ".es-schedule-timeline__range").size >= 9
      }

      body = driver.find_element(css: "body").text
      assert_no_match(/Combine periods/i, body)
      assert_no_match(/Clear selection/i, body)
      assert_no_match(/periods selected/i, body)
      assert_no_match(/Make a double period/i, body)
      assert_equal 0, driver.find_elements(css: '[data-daily-schedule-editor-target="periodSelect"]').size
      assert_equal 0, driver.find_elements(css: '[data-daily-schedule-editor-target="combineBtn"]').size
      assert_equal 0, driver.find_elements(css: "input.es-schedule-timeline__select, .es-schedule-timeline__select input").size
      assert_match(/08:10–08:50/, body)
      assert_match(/13:30–14:10/, body)
      assert_match(/14:10–14:30/, body)
      assert_match(/Unallocated time/, body)
      assert_match(/360/, body)
      assert_match(/9 lessons/i, body)
      capture(driver, output.join("11-editor-no-combine-1440.png"))

      driver.execute_script(<<~JS)
        const row = Array.from(document.querySelectorAll('.es-schedule-timeline__item'))
          .find((el) => /Unallocated/i.test(el.textContent || ''));
        row?.scrollIntoView({ block: 'center' });
      JS
      sleep 0.2
      capture(driver, output.join("12-unallocated-no-checkboxes-1440.png"))
      FileUtils.cp(output.join("12-unallocated-no-checkboxes-1440.png"), Rails.root.join("docs/acceptance/ED2-07S-R2-H2/after/unallocated-no-combine-1440.png"))

      click_button_js(driver, "Add break")
      wait.until { !driver.find_element(id: "activity-picker-dialog").attribute("hidden") }
      capture(driver, output.join("13-activity-modal-1440.png"))
      click_button_js(driver, "Add to schedule")
      wait.until {
        text = driver.find_element(css: "body").text
        text.include?("Morning break") || text.include?("Break")
      }

      transition = driver.find_elements(css: "#editor_transition_minutes").first
      if transition
        transition.clear
        transition.send_keys("5")
        driver.execute_script("arguments[0].dispatchEvent(new Event('change', { bubbles: true })); arguments[0].dispatchEvent(new Event('input', { bubbles: true }));", transition)
        sleep 0.8
        assert_match(/Between lessons|5 min/i, driver.find_element(css: "body").text)
      end

      click_button_js(driver, "Undo")
      sleep 0.5
      click_button_js(driver, "Redo")
      sleep 0.5

      [ [ 1280, 900 ], [ 768, 1024 ], [ 390, 844 ] ].each do |w, h|
        driver.manage.window.resize_to(w, h)
        sleep 0.3
        capture(driver, output.join("14-editor-#{w}.png"))
      end
    ensure
      driver.quit
    end
  end

  private

  def capture(driver, path)
    FileUtils.mkdir_p(File.dirname(path))
    driver.save_screenshot(path.to_s)
  end

  def set_named_time(driver, name, value)
    fields = driver.find_elements(css: %(input[name="#{name}"]))
    fields.each do |field|
      driver.execute_script(
        "const el = arguments[0]; el.hidden = false; el.removeAttribute('hidden'); el.value = arguments[1]; el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true }));",
        field,
        value
      )
    end
  end

  def click_button_js(driver, label)
    button = driver.find_elements(css: "button").find { |b| b.text.strip == label }
    driver.execute_script("arguments[0].click()", button) if button
  end
end

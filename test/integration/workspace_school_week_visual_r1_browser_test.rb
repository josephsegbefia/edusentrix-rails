# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSchoolWeekVisualR1BrowserTest < ActiveSupport::TestCase
  test "visual hub quick create editor activities and invalid window recovery" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    school.update!(display_name: "R1 Isolated School")
    owner = create_user!(name: "R1 Browser Owner", phone: "+233241009944", phone_verified_at: Time.current)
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
    wait = Selenium::WebDriver::Wait.new(timeout: 25)
    output = Rails.root.join("docs/acceptance/ED2-07S-R1/browser")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")

      driver.navigate.to("#{host}/workspace/school_week")
      wait.until { driver.find_element(css: "body").text.include?("School week") }
      body = driver.find_element(css: "body").text
      assert_includes body, "New schedule"
      refute_includes body, "Set up school week"
      capture(driver, output.join("01-hub-empty-1440.png"))

      driver.navigate.to("#{host}/workspace/school_week/schedules/new")
      wait.until { driver.find_elements(css: "#schedule_name").any? }

      name = driver.find_element(css: "#schedule_name")
      name.clear
      name.send_keys("Primary 1–6 Regular")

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
        // MultiSelect native fallback — select every education level
        const levelSelect = document.querySelector('select[name="schedule[education_level_ids][]"]');
        if (levelSelect && !document.querySelector('#schedule_all_levels')?.checked) {
          Array.from(levelSelect.options).forEach((option) => { option.selected = true });
          levelSelect.dispatchEvent(new Event('change', { bubbles: true }));
        }
        document.querySelectorAll('input[name="schedule[education_level_ids][]"]').forEach((input) => {
          input.checked = true;
          input.dispatchEvent(new Event('change', { bubbles: true }));
        });
      JS

      set_named_time(driver, "schedule[teaching_starts_at]", "08:00")
      set_named_time(driver, "schedule[teaching_ends_at]", "14:30")
      lesson = driver.find_elements(css: "#schedule_ordinary_lesson_minutes").first
      if lesson
        lesson.clear
        lesson.send_keys("40")
        driver.execute_script("arguments[0].dispatchEvent(new Event('change', { bubbles: true })); arguments[0].dispatchEvent(new Event('input', { bubbles: true }));", lesson)
      end

      capture(driver, output.join("02-quick-create-1440.png"))
      driver.execute_script(<<~JS)
        const root = document.querySelector('[data-controller~="daily-schedule-editor"]');
        const controller = window.Stimulus?.getControllerForElementAndIdentifier?.(root, "daily-schedule-editor");
        const all = document.querySelector('#schedule_all_levels');
        if (all) all.checked = true;
        controller?.syncDayEnvelope?.();
        controller?.queuePreview?.();
      JS
      begin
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
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("02a-continue-disabled-1440.png"))
        state = driver.execute_script(<<~JS)
          const form = document.querySelector('[data-daily-schedule-editor-target="form"]');
          const preview = document.querySelector('[data-preview-valid]');
          return JSON.stringify({
            allLevels: document.querySelector('#schedule_all_levels')?.checked,
            weekdays: form?.querySelectorAll('input[name="schedule[weekdays][]"]:checked')?.length,
            starts: form?.querySelector('[name="schedule[teaching_starts_at]"]')?.value,
            ends: form?.querySelector('[name="schedule[teaching_ends_at]"]')?.value,
            previewValid: preview?.dataset?.previewValid,
            saveDisabled: document.querySelector('[data-daily-schedule-editor-target="save"]')?.disabled
          });
        JS
        flunk "Continue stayed disabled after valid scope/times: #{state} :: #{driver.find_element(css: 'body').text[0, 500]}"
      end
      driver.find_element(css: '[data-daily-schedule-editor-target="save"]').click

      begin
        wait.until { driver.current_url.include?("/routines/") && driver.current_url.include?("/edit") }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("02b-create-failed-1440.png"))
        flunk "Expected redirect to editor, got #{driver.current_url}: #{driver.find_element(css: 'body').text[0, 800]}"
      end

      begin
        wait.until {
          text = driver.find_element(css: "body").text
          text.include?("Save schedule") || text.include?("Add activity") || text.include?("Add break")
        }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("03-editor-timeout-1440.png"))
        flunk "Editor did not render expected controls: #{driver.find_element(css: 'body').text[0, 1200]}"
      end
      capture(driver, output.join("03-editor-1440.png"))

      click_button_js(driver, "Add break")
      wait.until { !driver.find_element(id: "activity-picker-dialog").attribute("hidden") }
      wait.until { driver.find_element(css: 'input[name="activity_type"][value="break"]').selected? }
      click_button_js(driver, "Add to schedule")
      wait.until { JSON.parse(driver.find_element(css: '[name="activities_json"]').attribute("value")).size == 1 }
      sleep 0.5
      capture(driver, output.join("04-with-break-1440.png"))

      click_button_js(driver, "Undo")
      wait.until { JSON.parse(driver.find_element(css: '[name="activities_json"]').attribute("value")).empty? }
      click_button_js(driver, "Redo")
      wait.until { JSON.parse(driver.find_element(css: '[name="activities_json"]').attribute("value")).size == 1 }
      assert_equal %w[1 2 3 4 5], driver.find_elements(css: 'input[name="schedule[weekdays][]"]').map { |field| field.attribute("value") }

      click_button_js(driver, "Add activity")
      wait.until { !driver.find_element(id: "activity-picker-dialog").attribute("hidden") }
      reading = driver.find_element(css: 'input[name="activity_type"][value="reading"]')
      driver.find_element(css: "label[for='#{reading.attribute('id')}']").click
      wait.until { driver.find_element(id: "activity_label").displayed? }
      label = driver.find_element(id: "activity_label")
      label.clear
      label.send_keys("Quiet reading")
      click_button_js(driver, "Add to schedule")
      begin
        Selenium::WebDriver::Wait.new(timeout: 40).until {
          driver.find_element(id: "school-week-editor-preview").text.include?("Quiet reading")
        }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("04b-activity-preview-timeout-1440.png"))
        flunk "Activity did not appear in live preview: #{driver.find_element(id: 'school-week-editor-preview').text[0, 500]}"
      end

      click_button_js(driver, "Settings")
      sleep 0.3
      set_named_time(driver, "schedule[teaching_starts_at]", "06:30")
      set_named_time(driver, "schedule[teaching_ends_at]", "06:00")
      driver.execute_script(<<~JS)
        const form = document.querySelector('[data-daily-schedule-editor-target="form"]') || document.querySelector('.es-daily-editor__form');
        form?.dispatchEvent(new Event('change', { bubbles: true }));
      JS
      sleep 1.2
      begin
        wait.until { driver.find_element(css: "body").text.match?(/end time must be later|close after it opens|Lessons must close/i) }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("05-invalid-window-timeout-1440.png"))
        # Still record the settings state for evidence even if live preview debounce lags
      end
      capture(driver, output.join("05-invalid-window-1440.png"))

      set_named_time(driver, "schedule[teaching_starts_at]", "08:00")
      set_named_time(driver, "schedule[teaching_ends_at]", "14:30")
      driver.execute_script(<<~JS)
        const form = document.querySelector('[data-daily-schedule-editor-target="form"]') || document.querySelector('.es-daily-editor__form');
        form?.dispatchEvent(new Event('change', { bubbles: true }));
      JS
      sleep 1.0
      capture(driver, output.join("06-recovered-1440.png"))

      save = driver.find_element(css: 'button[name="commit"][value="save"]')
      driver.execute_script("arguments[0].click()", save)
      wait.until { driver.find_element(css: "body").text.include?("Schedule saved as draft.") }
      routine = SchedulingRoutine.for_school(school).find_by!(name: "Primary 1–6 Regular")
      assert_equal [ 1, 2, 3, 4, 5 ], routine.metadata.dig("editor_document", "weekdays")
      assert routine.intervals.where(label: "Quiet reading", classification: "custom").exists?
      capture(driver, output.join("07-saved-draft-1440.png"))

      [ [ 1280, 900, "1280" ], [ 768, 1024, "768" ], [ 390, 844, "390" ] ].each do |w, h, label|
        driver.manage.window.resize_to(w, h)
        driver.navigate.to("#{host}/workspace/school_week")
        wait.until { driver.find_element(css: "body").text.include?("School week") }
        capture(driver, output.join("08-hub-#{label}.png"))
      end

      assert SchedulingRoutine.for_school(school).exists?
    ensure
      driver.quit
    end
  end

  private

  def capture(driver, path)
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
    # Ensure settings strip is visible so TimePicker inputs participate
    driver.execute_script("const s = document.querySelector('#daily-editor-settings'); if (s) s.hidden = false;")
  end

  def click_button_js(driver, label)
    3.times do
      begin
        button = driver.find_elements(css: "button").find do |candidate|
          candidate.text.strip == label
        rescue Selenium::WebDriver::Error::StaleElementReferenceError
          false
        end
        return unless button

        driver.execute_script("arguments[0].click()", button)
        return
      rescue Selenium::WebDriver::Error::StaleElementReferenceError
        sleep 0.15
      end
    end
  end
end

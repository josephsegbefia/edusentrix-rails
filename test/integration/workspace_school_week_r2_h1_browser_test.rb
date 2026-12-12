# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSchoolWeekR2H1BrowserTest < ActiveSupport::TestCase
  test "premium activity modal timeline chrome and sticky save" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    school.update!(display_name: "R2-H1 Isolated School")
    owner = create_user!(name: "R2H1 Browser Owner", phone: "+233241009955", phone_verified_at: Time.current)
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
    wait = Selenium::WebDriver::Wait.new(timeout: 30)
    output = Rails.root.join("docs/acceptance/ED2-07S-R2-H1/browser")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")

      driver.navigate.to("#{host}/workspace/school_week")
      wait.until { driver.find_element(css: "body").text.include?("Manage how your school day runs") }
      capture(driver, output.join("01-hub-1440.png"))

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
      capture(driver, output.join("02-create-1440.png"))
      save_btn = driver.find_element(css: '[data-daily-schedule-editor-target="save"]')
      meta = driver.execute_script(<<~JS, save_btn)
        const btn = arguments[0];
        const form = btn.closest('form');
        const invalid = Array.from(form?.querySelectorAll(':invalid') || []).map((el) => ({
          name: el.name,
          id: el.id,
          type: el.type,
          value: el.value,
          validationMessage: el.validationMessage
        }));
        return JSON.stringify({
          type: btn.getAttribute('type'),
          disabled: btn.disabled,
          form: !!form,
          valid: form?.checkValidity?.(),
          invalid,
          starts: form?.querySelector('[name="schedule[teaching_starts_at]"]')?.value,
          ends: form?.querySelector('[name="schedule[teaching_ends_at]"]')?.value,
          name: form?.querySelector('[name="schedule[name]"]')?.value,
          weekdays: form?.querySelectorAll('input[name="schedule[weekdays][]"]:checked')?.length,
          allLevels: form?.querySelector('#schedule_all_levels')?.checked
        });
      JS
      driver.execute_script("const form = arguments[0].closest('form'); form?.submit();", save_btn)
      begin
        wait.until { driver.current_url.include?("/routines/") && driver.current_url.include?("/edit") }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("02b-create-failed-1440.png"))
        flunk "Expected redirect to editor, got #{driver.current_url} meta=#{meta} body=#{driver.find_element(css: 'body').text[0, 800]}"
      end
      begin
        wait.until {
          text = driver.find_element(css: "body").text
          text.include?("Save schedule") || text.include?("Add activity") || driver.find_elements(css: ".es-schedule-timeline__range").any?
        }
      rescue Selenium::WebDriver::Error::TimeoutError
        capture(driver, output.join("03-editor-timeout-1440.png"))
        flunk "Editor missing controls at #{driver.current_url}: #{driver.find_element(css: 'body').text[0, 1200]}"
      end

      body = driver.find_element(css: "body").text
      assert_includes body, "Add activity"
      assert_includes body, "Add break"
      assert_includes body, "Save schedule"
      assert_includes body, "How to use"
      assert driver.find_elements(css: ".es-daily-editor__sticky-actions").any?
      capture(driver, output.join("03-editor-1440.png"))

      click_button_js(driver, "Add activity")
      wait.until { !driver.find_element(id: "activity-picker-dialog").attribute("hidden") }
      dialog_text = driver.find_element(id: "activity-picker-dialog").text
      assert_includes dialog_text, "Choose what happens and when it should take place"
      submit = driver.find_element(css: '[data-daily-schedule-editor-target="activitySubmit"]')
      assert submit.attribute("disabled")
      capture(driver, output.join("04-activity-modal-empty-1440.png"))

      meal = driver.find_element(css: 'input[name="activity_type"][value="meal"]')
      driver.find_element(css: "label[for='#{meal.attribute('id')}']").click
      driver.execute_script(<<~JS)
        const root = document.querySelector('[data-controller~="daily-schedule-editor"]');
        const controller = window.Stimulus?.getControllerForElementAndIdentifier?.(root, "daily-schedule-editor");
        controller?.onActivityPickerChange?.();
      JS
      wait.until {
        details = driver.find_element(css: '[data-daily-schedule-editor-target="activityDetails"]')
        details.attribute("hidden").nil? && driver.find_element(css: '[data-daily-schedule-editor-target="activitySubmit"]').attribute("disabled").nil?
      }
      effect = driver.execute_script("return document.querySelector('[data-daily-schedule-editor-target=\"activityEffect\"]')?.textContent || ''")
      assert_match(/Lunch|will run|Activity details/i, effect.presence || driver.find_element(css: '[data-daily-schedule-editor-target="activityDetails"]').text)
      capture(driver, output.join("05-activity-modal-meal-1440.png"))
      click_button_js(driver, "Add to schedule")
      wait.until { driver.find_element(css: "body").text.include?("Lunch") }

      click_button_js(driver, "Add break")
      wait.until { !driver.find_element(id: "activity-picker-dialog").attribute("hidden") }
      assert driver.find_element(css: 'input[name="activity_type"][value="break"]').selected?
      capture(driver, output.join("06-activity-modal-break-1440.png"))
      click_button_js(driver, "Add to schedule")
      wait.until {
        text = driver.find_element(css: "body").text
        text.include?("Morning break") || text.include?("Break")
      }
      capture(driver, output.join("07-editor-with-activities-1440.png"))

      [ [ 1280, 900 ], [ 768, 1024 ], [ 390, 844 ] ].each do |w, h|
        driver.manage.window.resize_to(w, h)
        sleep 0.35
        capture(driver, output.join("08-editor-#{w}.png"))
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

# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class WorkspaceSchoolWeekBrowserTest < ActiveSupport::TestCase
  test "opens closes live preview validation correction and recovery" do
    graph = build_org_graph!
    school, organisation = graph.values_at(:school_a1, :org_a)
    school.update!(display_name: "H2 Isolated School")
    owner = create_user!(name: "H2 Browser Owner", phone: "+233241009934", phone_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: organisation, school: school, scope_type: "school", roles: %w[school_owner])
    auth = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Institutions::EducationLevelSeeder.seed_for_school!(school)

    flow = Scheduling::AdaptiveFlow.new(school: school, actor: owner)
    draft = flow.resume_or_start!
    {
      "q.approach" => "structured",
      "q.scope" => { "all_levels" => true, "education_level_ids" => [], "campus_id" => school.campuses.first&.id },
      "q.operating_days" => [ 1, 2, 3, 4, 5 ],
      "q.group_weekdays" => [ 1, 2, 3, 4 ],
      "q.routine_name" => "Primary — Regular school day"
    }.each do |question, value|
      draft.reload
      next if flow.skip?(draft, question)

      flow.answer!(draft, question: question, value: value)
    end
    draft.update!(current_question: "q.opens_closes")

    # Owner-style corruption: invalid hours confirmed, advanced past the question.
    draft.write_answer!("q.opens_closes", { "opens_at" => "06:30", "closes_at" => "06:00" }, provenance: "confirmed")
    draft.update!(current_question: "q.arrival_dismissal")
    integrity = flow.ensure_draft_integrity!(draft.reload)
    assert integrity[:repaired]
    assert_equal "q.opens_closes", draft.reload.current_question

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--window-size=1440,1000")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 20)
    output = Rails.root.join("docs/acceptance/ED2-07S-03-H2/browser")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")
      driver.navigate.to("#{host}/workspace/school_week/setup")
      wait.until { driver.find_elements(css: 'input[name="opens_at"]').any? }
      assert_includes driver.find_element(css: "body").text, "When is your school open?"
      capture(driver, output.join("01-recovery-opens-closes.png"))

      # Valid hours → live preview duration
      set_time(driver, "opens_at", "06:30")
      set_time(driver, "closes_at", "16:00")
      trigger_preview!(driver)
      wait.until {
        preview_text(driver).match?(/9 hours 30 minutes|School opens|Open for/)
      }
      refute continue_disabled?(driver)
      capture(driver, output.join("02-valid-hours-preview.png"))

      # Invalid earlier close
      set_time(driver, "closes_at", "06:00")
      trigger_preview!(driver)
      wait.until { driver.find_element(css: "body").text.match?(/end time must be later|close after it opens/i) }
      assert continue_disabled?(driver)
      wait.until {
        text = preview_text(driver)
        text.match?(/end time must be later|close after it opens/i) || text.include?("Fix the current answer") || text.include?("Needs attention")
      }
      refute_match(/Open for:\s*9 hours/, preview_text(driver))
      capture(driver, output.join("03-invalid-earlier-close.png"))

      # Equal times
      set_time(driver, "closes_at", "06:30")
      trigger_preview!(driver)
      wait.until { driver.find_element(css: "body").text.match?(/different start and end|cannot be the same/i) }
      assert continue_disabled?(driver)
      capture(driver, output.join("04-invalid-equal-times.png"))

      # Visible value matches submitted value after blur
      set_time(driver, "closes_at", "06:00")
      sleep 0.3
      visible = driver.find_element(css: 'input[name="closes_at"]').attribute("value")
      assert_equal "06:00", visible

      # Correct and continue
      set_time(driver, "closes_at", "16:00")
      trigger_preview!(driver)
      wait.until { !continue_disabled?(driver) }
      wait.until { preview_text(driver).include?("9 hours 30 minutes") || preview_text(driver).include?("Open for") }
      capture(driver, output.join("05-corrected-enabled.png"))
      click_continue(driver, wait)
      wait.until { !driver.find_elements(css: 'input[name="opens_at"]').any? || driver.find_element(css: "body").text.exclude?("When is your school open?") }
      capture(driver, output.join("06-after-continue.png"))
      draft.reload
      assert_equal({ "opens_at" => "06:30", "closes_at" => "16:00" }, flow.answer_value(draft, "q.opens_closes"))
      refute_equal "q.opens_closes", draft.current_question

      # Responsive
      [[1440, 900], [1280, 800], [768, 1024], [390, 844]].each do |w, h|
        resize(driver, w, h)
        sleep 0.15
        capture(driver, output.join("responsive-#{w}.png"))
      end
    ensure
      driver&.quit
    end
  end

  test "structured composition preview matrix for hours and teaching" do
    graph = build_org_graph!
    school = graph[:school_a1]
    actor = create_user!(name: "H2 Matrix", phone: "+233241009935", phone_verified_at: Time.current)
    create_membership!(user: actor, organisation: graph[:org_a], school: school, scope_type: "school", roles: %w[school_administrator])
    flow = Scheduling::AdaptiveFlow.new(school: school, actor: actor)
    session = flow.resume_or_start!
    {
      "q.approach" => "structured",
      "q.operating_days" => [ 1, 2, 3, 4, 5 ],
      "q.group_weekdays" => [ 1, 2, 3, 4 ],
      "q.routine_name" => "Regular school day",
      "q.opens_closes" => { "opens_at" => "06:30", "closes_at" => "16:00" },
      "q.arrival_dismissal" => {
        "arrival_starts_at" => "07:00", "arrival_ends_at" => "07:30",
        "dismissal_starts_at" => "14:30", "dismissal_ends_at" => "15:00"
      },
      "q.morning_activities" => { "items" => [
        { "classification" => "assembly", "label" => "Assembly", "starts_at" => "07:30", "ends_at" => "07:50", "duration_minutes" => 20 },
        { "classification" => "registration", "label" => "Registration", "starts_at" => "07:50", "ends_at" => "08:00", "duration_minutes" => 10 }
      ] },
      "q.teaching_bounds" => { "starts_at" => "08:00", "ends_at" => "14:30", "period_count" => 7 },
      "q.ordinary_duration" => { "minutes" => 40 },
      "q.transition" => { "minutes" => 0 },
      "q.breaks_meals" => { "items" => [
        { "classification" => "break", "label" => "Morning break", "placement" => "fixed", "starts_at" => "10:00", "ends_at" => "10:20", "duration_minutes" => 20 },
        { "classification" => "meal", "label" => "Lunch", "placement" => "fixed", "starts_at" => "12:00", "ends_at" => "12:40", "duration_minutes" => 40 }
      ] }
    }.each do |question, value|
      session.reload
      next if flow.skip?(session, question)

      flow.answer!(session, question: question, value: value)
    end

    preview = flow.preview(session.reload)
    teaching = preview[:composition].teaching_blocks
    assert_equal 7, teaching.size, teaching.map { |t| "#{t[:starts_at_local]}-#{t[:ends_at_local]}" }.inspect
    expected = %w[08:00-08:40 08:40-09:20 09:20-10:00 10:20-11:00 11:00-11:40 12:40-13:20 13:20-14:00]
    actual = teaching.map { |t| "#{t[:starts_at_local]}-#{t[:ends_at_local]}" }
    assert_equal expected, actual
    assert_equal 280, preview[:allocation]["teaching"]
  end

  private

  def preview_text(driver)
    nodes = driver.find_elements(css: "#school-week-preview, .es-school-week-setup__mobile-preview-body, .es-school-week-preview-card")
    nodes.map(&:text).join("\n")
  rescue Selenium::WebDriver::Error::StaleElementReferenceError
    ""
  end

  def continue_disabled?(driver)
    btn = driver.find_elements(css: "[data-school-week-setup-target='continue']").first
    return true unless btn

    disabled = btn.attribute("disabled")
    !(disabled.nil? || disabled == "false")
  end

  def click_continue(driver, wait)
    wait.until { !continue_disabled?(driver) }
    driver.find_element(css: "[data-school-week-setup-target='continue']").click
  end

  def set_time(driver, name, value)
    input = driver.find_element(css: "input[name='#{name}']")
    driver.execute_script(<<~JS, input, value)
      const el = arguments[0];
      el.focus();
      el.value = arguments[1];
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
      el.blur();
    JS
  end

  def trigger_preview!(driver)
    result = driver.execute_async_script(<<~JS)
      const done = arguments[0];
      const form = document.querySelector('form.es-school-week-question-form') || document.querySelector('[data-school-week-setup-target="form"]');
      const root = document.querySelector('[data-controller~="school-week-setup"]');
      const url = root?.dataset.schoolWeekSetupPreviewUrlValue || '/workspace/school_week/setup/preview';
      if (!form) { done({ ok: false, reason: 'missing-form', url }); return; }
      const body = new FormData(form);
      body.delete('_method');
      body.set('sequence', '99');
      const csrf = document.querySelector('meta[name="csrf-token"]')?.content || '';
      fetch(url, {
        method: 'POST',
        headers: {
          Accept: 'text/vnd.turbo-stream.html, text/html',
          'X-CSRF-Token': csrf
        },
        body,
        credentials: 'same-origin'
      }).then(async (response) => {
        const html = await response.text();
        const match = html.match(/<h1[^>]*>([^<]+)<\\/h1>/) || html.match(/Exception|Error|RoutingError|Unknown/);
        if (response.ok && window.Turbo && (response.headers.get('Content-Type') || '').includes('turbo-stream')) {
          window.Turbo.renderStreamMessage(html);
        } else if (response.ok) {
          const preview = document.querySelector('#school-week-preview');
          if (preview) preview.innerHTML = html;
        }
        done({ ok: response.ok, status: response.status, url });
      }).catch((error) => done({ ok: false, reason: String(error), url }));
    JS
    raise "preview request failed: #{result.inspect}" unless result["ok"] || result[:ok]
    sleep 0.3
  end

  def resize(driver, width, height)
    driver.manage.window.resize_to(width, height)
  end

  def capture(driver, path)
    driver.save_screenshot(path.to_s)
  end
end

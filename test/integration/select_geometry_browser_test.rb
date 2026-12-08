# frozen_string_literal: true

require "test_helper"

# ED2-01B-M1-H1 / ED2-02G: browser geometry against an ephemeral in-process app server.
# Uses Selenium directly (not ActionDispatch::SystemTestCase) to avoid CDP reset flakiness.
# Does not start a detached long-lived Puma and does not use the owner's :3000 process.
class SelectGeometryBrowserTest < ActiveSupport::TestCase
  test "standard select panel geometry matches trigger on design studio" do
    require "selenium-webdriver"
    require "capybara/server"
  rescue LoadError => e
    skip "browser test dependencies unavailable: #{e.message}"
  else
    skip "Design Studio disabled" unless DesignStudio.enabled?

    previous = ENV["DESIGN_STUDIO_ENABLED"]
    ENV["DESIGN_STUDIO_ENABLED"] = "true"

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot

    opts = Selenium::WebDriver::Chrome::Options.new
    opts.add_argument("--headless=new")
    opts.add_argument("--window-size=1440,900")
    opts.add_argument("--disable-gpu")

    driver = begin
      Selenium::WebDriver.for(:chrome, options: opts)
    rescue StandardError => e
      skip "browser driver unavailable: #{e.class}: #{e.message}"
    end
    begin
      driver.navigate.to("http://#{server.host}:#{server.port}/design-studio/selection")
      sleep 0.8
      driver.find_element(css: ".es-select__trigger").click
      sleep 0.4

      metrics = driver.execute_script(<<~JS)
        const trigger = document.querySelector('.es-select__trigger[aria-expanded="true"]');
        const panel = Array.from(document.querySelectorAll('.es-select__panel')).find((p) => !p.hidden);
        if (!trigger || !panel) return { error: 'missing' };
        const clear = trigger.querySelector('.es-select__clear');
        const chevron = trigger.querySelector('.es-select__chevron');
        const t = trigger.getBoundingClientRect();
        const p = panel.getBoundingClientRect();
        const inside = (el) => {
          if (!el) return true;
          const r = el.getBoundingClientRect();
          return r.top >= t.top - 2 && r.bottom <= t.bottom + 2 && r.left >= t.left - 2 && r.right <= t.right + 2;
        };
        return {
          widthDelta: Math.abs(p.width - t.width),
          leadingDelta: Math.abs(p.x - t.x),
          gap: p.y - (t.y + t.height),
          clearInside: inside(clear),
          chevronInside: inside(chevron),
          outsideClear: document.querySelectorAll('.es-select > .es-select__clear').length,
          hasOverlayRootClass: panel.classList.contains('es-overlay-root'),
          overflowRight: p.x + p.width > window.innerWidth + 1,
          overflowLeft: p.x < -1
        };
      JS

      assert_nil metrics["error"], "expected open select panel"
      assert_operator metrics["widthDelta"], :<=, 4.0
      assert_operator metrics["leadingDelta"], :<=, 4.0
      assert metrics["gap"].between?(2.0, 12.0), "expected gap below trigger, got #{metrics['gap']}"
      assert metrics["clearInside"]
      assert metrics["chevronInside"]
      assert_equal 0, metrics["outsideClear"]
      refute metrics["hasOverlayRootClass"]
      refute metrics["overflowRight"]
      refute metrics["overflowLeft"]
    ensure
      driver&.quit
      if previous.nil?
        ENV.delete("DESIGN_STUDIO_ENABLED")
      else
        ENV["DESIGN_STUDIO_ENABLED"] = previous
      end
    end
  end
end

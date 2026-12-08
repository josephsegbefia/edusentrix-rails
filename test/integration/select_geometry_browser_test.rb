# frozen_string_literal: true

require "test_helper"

# ED2-01B-M1-H1: browser geometry assertions against a live Studio URL.
# Uses Selenium directly (not ActionDispatch::SystemTestCase) to avoid CDP reset flakiness.
class SelectGeometryBrowserTest < ActiveSupport::TestCase
  LIVE_URL = ENV.fetch("EDUSENTRIX_STUDIO_URL", "http://127.0.0.1:3001")

  test "standard select panel geometry matches trigger on live studio" do
    require "selenium-webdriver"
  rescue LoadError
    skip "selenium-webdriver not available"
  else
    skip "Design Studio disabled" unless DesignStudio.enabled?

    opts = Selenium::WebDriver::Chrome::Options.new
    opts.add_argument("--headless=new")
    opts.add_argument("--window-size=1440,900")
    opts.add_argument("--disable-gpu")

    driver = Selenium::WebDriver.for(:chrome, options: opts)
    begin
      driver.navigate.to("#{LIVE_URL}/design-studio/selection")
      sleep 1.0
      driver.find_element(css: ".es-select__trigger").click
      sleep 0.5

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
    rescue Selenium::WebDriver::Error::UnknownError => e
      skip "Live studio unreachable at #{LIVE_URL}: #{e.message}"
    ensure
      driver&.quit
    end
  end
end

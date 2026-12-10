# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

class MarketingRefreshBrowserTest < ActiveSupport::TestCase
  test "public pages menus previews and enquiry recovery work at desktop tablet and phone sizes" do
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 12)
    output = Rails.root.join("tmp/marketing-review")
    FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    paths = [ "/", "/solutions", *Marketing::SolutionCatalogue.slugs.map { |slug| "/solutions/#{slug}" },
      "/products", *Marketing::ProductCatalogue.slugs.map { |slug| "/products/#{slug}" },
      "/for-schools", "/about", "/get-started", "/request-demo" ]

    begin
      { desktop: [ 1440, 1000 ], tablet: [ 834, 1112 ], mobile: [ 390, 844 ] }.each do |viewport, dimensions|
        width, height = dimensions
        driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: height, deviceScaleFactor: 1, mobile: width < 600)
        paths.each do |path|
          driver.navigate.to("#{host}#{path}")
          wait.until { driver.find_elements(css: "main h1").any? }
          driver.execute_async_script("document.fonts.ready.then(arguments[0])")
          driver.execute_script("document.querySelectorAll('img[loading]').forEach((img) => img.loading = 'eager')")
          wait.until { driver.execute_script("return Array.from(document.images).every((img) => img.complete && img.naturalWidth > 0)") }
          assert_equal 1, driver.find_elements(css: "main h1").size, path
          assert_equal width, driver.execute_script("return innerWidth"), path
          refute driver.execute_script("return document.documentElement.scrollWidth > innerWidth"), "Overflow at #{path}, #{width}px"
          text = driver.find_element(css: "body").text
          refute_match(/early.access|not a released|not a production|before public launch|as the product matures|marketing concept|intended capabilities|not verified screenshots/i, text, path)
          if driver.find_elements(css: ".es-mkt-cta-band").any?
            verify_contrast(driver, [
              [ ".es-mkt-cta-band .es-mkt-h2", ".es-mkt-cta-band__grid" ],
              [ ".es-mkt-cta-band .es-mkt-lead", ".es-mkt-cta-band__grid" ],
              [ ".es-mkt-cta-band .es-btn--secondary", ".es-mkt-cta-band .es-btn--secondary" ],
              [ ".es-mkt-cta-band .es-btn--ghost", ".es-mkt-cta-band__grid" ]
            ])
          end
          name = path == "/" ? "home" : path.delete_prefix("/").tr("/", "-")
          capture(driver, output.join("#{viewport}-#{name}.png"))
        end
      end

      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 1440, height: 1000, deviceScaleFactor: 1, mobile: false)
      driver.navigate.to("#{host}/")
      solutions = driver.find_element(css: '[data-marketing-nav-target="solutionsButton"]')
      solutions.send_keys(:arrow_down)
      wait.until { driver.find_element(id: "es-mkt-solutions-menu").displayed? }
      assert driver.execute_script("return document.activeElement.closest('#es-mkt-solutions-menu') !== null")
      assert_equal 6, driver.find_elements(css: "#es-mkt-solutions-menu .es-mkt-mega__link").size
      capture(driver, output.join("desktop-solutions-menu.png"))
      driver.action.send_keys(:escape).perform
      assert_equal "false", solutions.attribute("aria-expanded")
      assert_equal "solutionsButton", driver.execute_script("return document.activeElement.dataset.marketingNavTarget")
      driver.find_element(css: '[data-marketing-nav-target="productsButton"]').click
      assert driver.find_element(id: "es-mkt-products-menu").displayed?
      assert_equal 3, driver.find_elements(css: "#es-mkt-products-menu .es-mkt-mega__link").size
      capture(driver, output.join("desktop-products-menu.png"))
      driver.action.send_keys(:escape).perform

      %w[owner admin teacher bursar parent].each do |persona|
        driver.find_element(id: "showcase-tab-#{persona}").click
        assert driver.find_element(id: "showcase-panel-#{persona}").displayed?
        if persona == "owner"
          image = driver.find_element(css: '#showcase-panel-owner [data-marketing-preview-target="image"]')
          assert_includes image.attribute("src"), "marketing/screenshots/owner-home"
          assert_operator driver.execute_script("return arguments[0].naturalWidth", image), :>, 1000
        else
          assert driver.find_element(css: "#showcase-panel-#{persona} [data-preview-kind='role-composition']").displayed?
        end
        capture(driver, output.join("desktop-persona-#{persona}.png"))
      end
      driver.find_element(id: "showcase-tab-owner").click
      verify_contrast(driver)
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ])
      assert driver.execute_script("return getComputedStyle(document.querySelector('.es-mkt-persona__tab')).transitionDuration.split(',').every((v) => parseFloat(v) === 0)")
      driver.execute_cdp("Emulation.setEmulatedMedia", features: [])

      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true)
      driver.execute_script("scrollTo(0,0)")
      driver.find_element(css: '[data-marketing-nav-target="button"]').click
      assert driver.find_element(id: "es-mkt-mobile-nav").displayed?
      assert_equal "Close menu", driver.execute_script("return document.activeElement.textContent.trim()")
      capture(driver, output.join("mobile-menu.png"))
      driver.action.send_keys(:escape).perform
      assert_equal "false", driver.find_element(css: '[data-marketing-nav-target="button"]').attribute("aria-expanded")
      driver.find_element(id: "showcase-tab-teacher").click
      capture(driver, output.join("mobile-persona-teacher.png"))

      # These public links keep their normal authentication destinations.
      %w[sign-in register].each do |path|
        driver.navigate.to("#{host}/#{path}")
        wait.until { driver.find_elements(css: "h1").any? }
        assert_includes driver.current_url, path
      end

      driver.navigate.to("#{host}/request-demo?solution=Finance")
      wait.until { driver.find_elements(id: "marketing_enquiry_full_name").any? }
      assert_equal "Finance", driver.find_element(id: "marketing_enquiry_solution_interest").attribute("value")
      { full_name: "Alex School Leader", organisation_name: "Example School", country: "Ghana", contact: "school@example.test" }.each do |field, value|
        driver.find_element(id: "marketing_enquiry_#{field}").send_keys(value)
      end
      driver.execute_script(<<~JS)
        const form = document.querySelector('form.es-mkt-form');
        form.querySelector('[name="marketing_enquiry[full_name]"]').value = '';
        HTMLFormElement.prototype.submit.call(form);
      JS
      wait.until { driver.find_elements(css: ".es-mkt-form__errors").any? }
      assert_equal "true", driver.find_element(id: "marketing_enquiry_full_name").attribute("aria-invalid")
      capture(driver, output.join("mobile-enquiry-error.png"))
      assert_equal "school@example.test", driver.find_element(id: "marketing_enquiry_contact").attribute("value")
      driver.find_element(id: "marketing_enquiry_full_name").send_keys("Alex School Leader")
      assert_difference "MarketingEnquiry.count", 1 do
        driver.find_element(css: ".es-mkt-form button[type='submit']").click
        wait.until { driver.current_url.include?("/thank-you") }
      end
      assert_includes driver.find_element(css: "main").text, "has been received"
      capture(driver, output.join("mobile-enquiry-success.png"))
      driver.navigate.to("#{host}/thank-you")
      assert_includes driver.find_element(css: "main").text, "right place"
      capture(driver, output.join("mobile-no-confirmation.png"))
      errors = driver.logs.get(:browser).select { |entry| entry.level == "SEVERE" && !entry.message.include?("422") }
      assert_empty errors, "Unexpected browser errors: #{errors.map(&:message).join('; ')}"
    rescue StandardError, Minitest::Assertion
      driver.save_screenshot(output.join("failure.png"))
      raise
    ensure
      driver.quit
    end
  end

  private

  def capture(driver, path)
    driver.execute_async_script(<<~JS)
      const done = arguments[0];
      (async () => {
        await Promise.all(Array.from(document.images).map((img) => img.decode().catch(() => {})));
        const frame = () => new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(resolve)));
        for (let y = 0; y < document.documentElement.scrollHeight; y += innerHeight * .8) {
          scrollTo(0, y); await frame();
        }
        scrollTo(0, 0); await frame(); done();
      })();
    JS
    size = driver.execute_script("return { width: innerWidth, height: document.documentElement.scrollHeight }")
    result = driver.execute_cdp("Page.captureScreenshot", captureBeyondViewport: true, clip: { x: 0, y: 0, width: size["width"], height: size["height"], scale: 1 })
    File.binwrite(path, Base64.decode64(result.fetch("data")))
  end

  def verify_contrast(driver, pairs = [
    [ ".es-mkt-hero .es-mkt-lead", ".es-mkt-hero" ],
    [ ".es-mkt-persona__tab.is-active", ".es-mkt-persona__tab.is-active" ],
    [ ".es-mkt-cta-band .es-mkt-lead", ".es-mkt-cta-band__grid" ]
  ])
    ratios = driver.execute_script(<<~JS, pairs)
      const ctx = document.createElement('canvas').getContext('2d');
      const lum = (value) => {
        ctx.clearRect(0,0,1,1); ctx.fillStyle = value; ctx.fillRect(0,0,1,1);
        return Array.from(ctx.getImageData(0,0,1,1).data).slice(0,3)
          .map((v) => { v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; })
          .reduce((n,v,i) => n + v * [.2126,.7152,.0722][i],0);
      };
      return arguments[0].map(([t,b]) => {
        const a = lum(getComputedStyle(document.querySelector(t)).color), c = lum(getComputedStyle(document.querySelector(b)).backgroundColor);
        return (Math.max(a,c)+.05)/(Math.min(a,c)+.05);
      });
    JS
    ratios.each { |ratio| assert_operator ratio, :>=, 4.5 }
  end
end

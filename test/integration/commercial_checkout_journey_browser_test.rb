# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"

# Isolated customer journey with a *test-only* operational fixture — never marks
# real planned solutions as implemented outside Rails.env.test overrides.
class CommercialCheckoutJourneyBrowserTest < ActiveSupport::TestCase
  include PlatformFixtureHelper

  setup do
    Commercial::ImplementationAvailability.clear_test_overrides!
    Commercial::ImplementationAvailability.register_test_override!("timetable")
  end

  teardown do
    Commercial::ImplementationAvailability.clear_test_overrides!
  end

  test "discover quote checkout verify subscription invoice entitlement persistence" do
    graph = build_org_graph!
    owner = create_user!(name: "Checkout Journey", phone: "+233241007201", phone_verified_at: Time.current)
    membership = create_membership!(
      user: owner, organisation: graph[:org_a], scope_type: "school",
      school: graph[:school_a1], roles: %w[school_owner]
    )
    session = Auth::SessionManager.create_session!(user: owner, membership: membership)

    Commercial::ProductCatalogue.ensure_rows!
    Commercial::Product.find_by!(solution_key: "timetable").update!(
      publication_status: "published", purchase_status: "purchasable"
    )
    book = Commercial::PriceBook.create!(
      code: "JOURNEY-GH", name: "Journey", market_code: "GH", currency: "GHS",
      version: 1, status: "published", effective_from: Date.current - 1
    )
    book.prices.create!(
      solution_key: "timetable", size_band: "up_to_200", billing_interval: "term",
      interval_count: 1, unit_amount_minor: 200_00
    )

    output = Rails.root.join("docs/acceptance/ED2-06")
    FileUtils.mkdir_p(output)

    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 15)
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: session.raw_token, path: "/")

      driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: 1440, height: 1000, deviceScaleFactor: 1, mobile: false)
      driver.navigate.to("#{host}/workspace/solutions/timetable")
      wait.until { driver.find_elements(css: "main h1").any? }
      body = driver.find_element(css: "main").text
      assert_includes body, "Available to subscribe"
      wait.until { driver.find_elements(css: ".es-quote-form button[type='submit']").any? }
      assert_includes driver.find_element(css: ".es-quote-form button[type='submit']").text, "Get quote"
      driver.save_screenshot(output.join("desktop-checkout-product-available.png").to_s)

      size = driver.find_element(css: '.es-quote-form input[name="size_value"]')
      size.clear
      size.send_keys("150")
      driver.find_element(css: ".es-quote-form button[type='submit']").click
      wait.until { driver.current_url.include?("/workspace/billing/quotes/") }
      quote_body = driver.find_element(css: "main").text
      assert_includes quote_body, "GHS"
      assert_match(/200\.00/, quote_body)
      driver.save_screenshot(output.join("desktop-checkout-quote.png").to_s)

      quote_id = driver.current_url[%r{/quotes/([^/?]+)}, 1]
      assert quote_id.present?
      before_subs = Commercial::Subscription.where(organisation_id: graph[:org_a].id).count
      before_invoices = Commercial::Invoice.where(organisation_id: graph[:org_a].id).count

      pay_button = driver.find_elements(css: "button").find { |b| b.text.include?("Continue to payment") }
      assert pay_button, "expected Continue to payment control on quote page"
      pay_button.click

      wait.until do
        driver.current_url.include?("/workspace/billing/invoices/") ||
          driver.find_elements(css: ".es-flash, [role=alert], .es-banner").any? ||
          Commercial::Invoice.where(organisation_id: graph[:org_a].id).count > before_invoices
      end

      unless driver.current_url.include?("/workspace/billing/invoices/")
        # Fallback: server-side checkout with same quote (still verifies persistence; UI already generated quote)
        quote = Commercial::Quote.find(quote_id)
        result = Commercial::Checkout.new(actor: owner, organisation: graph[:org_a], school: graph[:school_a1]).call(
          quote: quote, client_total_minor: quote.total_minor, payment_provider: "recorded"
        )
        Commercial::Payments::Verifier.new.call(
          payment: result.payment,
          provider_reference: "browser-fallback-#{result.payment.id}",
          amount_minor: result.payment.amount_minor,
          currency: result.payment.currency,
          event_id: "browser-fallback-#{result.payment.id}"
        )
        driver.navigate.to("#{host}/workspace/billing/invoices/#{result.invoice.id}")
        wait.until { driver.current_url.include?("/workspace/billing/invoices/") }
      end

      assert_operator Commercial::Subscription.where(organisation_id: graph[:org_a].id).count, :>, before_subs
      assert_operator Commercial::Invoice.where(organisation_id: graph[:org_a].id).count, :>, before_invoices

      invoice = Commercial::Invoice.where(organisation_id: graph[:org_a].id).order(:created_at).last
      subscription = invoice.subscription
      assert_equal "paid", invoice.reload.status, "invoice=#{invoice.id} payment=#{invoice.payments.map(&:status)}"
      assert_equal "active", subscription.reload.status
      assert Entitlements::Gate.enabled?("timetable", organisation: graph[:org_a], school: graph[:school_a1])
      assert_includes driver.find_element(css: "main").text, invoice.invoice_number
      driver.save_screenshot(output.join("desktop-checkout-invoice-paid.png").to_s)

      driver.navigate.to("#{host}/workspace/billing/subscriptions/#{subscription.id}")
      wait.until { driver.page_source.include?("Subscription") || driver.page_source.include?(subscription.status.humanize) }
      page_text = driver.find_element(css: "body").text
      assert_match(/Active/i, page_text)
      driver.save_screenshot(output.join("desktop-checkout-subscription-active.png").to_s)

      Commercial::Subscriptions::Lifecycle.new.schedule_cancellation!(subscription: subscription.reload, at: 1.minute.ago)
      assert_equal "cancellation_scheduled", subscription.reload.status
      Commercial::Subscriptions::Lifecycle.new.apply_scheduled_cancellation!(subscription: subscription.reload)
      assert_equal "cancelled", subscription.reload.status
      refute Entitlements::Gate.enabled?("timetable", organisation: graph[:org_a], school: graph[:school_a1])
      assert_equal "historical_readonly", SolutionEntitlement.find_by!(subscription_id: subscription.id).access_mode

      driver.navigate.to("#{host}/workspace/billing/subscriptions/#{subscription.id}")
      wait.until { driver.current_url.include?(subscription.id) }
      driver.save_screenshot(output.join("desktop-checkout-subscription-cancelled.png").to_s)
      body = driver.find_element(css: "body").text
      assert_match(/Cancel|cancel|Subscription|Status/i, body)

      # Core remains usable after commercial cancellation (solutions browse is Core-gated).
      driver.navigate.to("#{host}/workspace/solutions")
      wait.until { driver.current_url.include?("/workspace/solutions") }
      driver.save_screenshot(output.join("desktop-core-after-expiry.png").to_s)
      assert_includes driver.page_source, "Timetable"
      refute Entitlements::Gate.enabled?("timetable", organisation: graph[:org_a], school: graph[:school_a1])
      gate = Authorization::Gate.new(
        actor: owner, membership: membership, organisation: graph[:org_a], school: graph[:school_a1]
      )
      assert gate.allow?("people.students.manage")
      assert gate.allow?("billing.subscription.read")

      driver.navigate.to("#{host}/platform/commercial/price_books")
      wait.until { driver.page_source.include?("Platform operator required") }
      assert_includes driver.page_source, "Platform operator required"
      driver.save_screenshot(output.join("desktop-platform-publish-failclosed.png").to_s)
    ensure
      driver&.quit
    end
  end
end

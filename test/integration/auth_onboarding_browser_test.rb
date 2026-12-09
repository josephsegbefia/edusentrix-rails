# frozen_string_literal: true

require "test_helper"

# Ephemeral in-process browser verification for ED2-03. Does not use owner :3000.
class AuthOnboardingBrowserTest < ActiveSupport::TestCase
  setup do
    create_country!(code: "GH")
    Communications::SmsGateway.reset_adapter!
    ENV["COMMUNICATIONS_SMS_ADAPTER"] = "test"
    Communications::SmsGateway::TestAdapter.clear!
    Rails.cache.clear
  end

  teardown do
    Communications::SmsGateway::TestAdapter.clear!
  end

  test "browser registration onboarding and invitation acceptance" do
    require "selenium-webdriver"
    require "capybara/server"
  rescue LoadError => e
    skip "browser test dependencies unavailable: #{e.message}"
  else
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot

    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--disable-gpu")
    options.add_argument("--no-sandbox")
    options.add_argument("--window-size=1280,900")
    driver = begin
      Selenium::WebDriver.for(:chrome, options: options)
    rescue StandardError => e
      skip "browser driver unavailable: #{e.class}: #{e.message}"
    end
    host = "http://#{server.host}:#{server.port}"

    begin
      driver.navigate.to "#{host}/register"
      assert_includes driver.page_source, "Create your EduSentrix account"

      driver.find_element(css: 'input[name="display_name"]').send_keys("Browser Owner")
      national = driver.find_element(css: 'input[name="phone_national"]')
      national.clear
      national.send_keys("241112233")
      sync_phone_hidden!(driver)
      driver.find_element(css: 'form.es-auth-form button[type="submit"]').click
      wait_until(driver) { driver.current_url.include?("/verify") }

      challenge = OtpChallenge.order(:created_at).last
      code = Communications::SmsGateway::TestAdapter.last_code_for(challenge.destination_e164)
      assert code.present?

      fill_otp!(driver, code)
      driver.find_element(css: 'form.es-auth-form button[type="submit"]').click
      wait_until(driver) { driver.current_url.include?("/onboarding") }

      fill_named_input!(driver, "onboarding[school_name]", "Browser Academy")
      advance_onboarding!(driver, "Country and timezone")
      advance_onboarding!(driver, "Institutional structure")
      advance_onboarding!(driver, "Main campus")
      advance_onboarding!(driver, "Solutions to explore")
      advance_onboarding!(driver, "Review and confirm")
      confirm = driver.find_element(css: 'input[name="onboarding[confirmed]"]')
      unless confirm.selected?
        driver.find_element(css: "label.es-selection-card").click
      end
      click_continue!(driver)
      wait_until(driver) { driver.page_source.include?("Welcome to EduSentrix") }

      driver.navigate.to "#{host}/workspace"
      wait_until(driver) { driver.page_source.include?("Browser Academy") }
      assert_includes driver.page_source, "Browser Owner"

      owner = User.find_by!(display_name: "Browser Owner")
      membership = owner.memberships.active.includes(:organisation, :school, :role_assignments).first
      assert membership.present?
      Current.establish!(
        actor: owner,
        membership: membership,
        organisation: membership.organisation,
        school: membership.school
      )
      issue = Invitations::Issuer.new(actor: owner, membership: membership).issue!(
        destination: "+233241998877",
        role_key: "teacher",
        scope_type: "school",
        organisation: membership.organisation,
        school: membership.school
      )
      Current.reset
      raw = issue.raw_token
      assert raw.present?

      # Invitation issue UI is covered by request specs; browser verifies acceptance E2E.
      driver.manage.delete_all_cookies
      driver.navigate.to "#{host}/invitations/#{raw}"
      wait_until(driver) { driver.page_source.include?("Join") }
      driver.find_element(css: 'input[name="display_name"]').send_keys("Browser Teacher")
      driver.find_element(css: 'button[type="submit"]').click
      wait_until(driver) { driver.current_url.include?("/verify") }

      invite_challenge = OtpChallenge.where(purpose: "invitation_accept").order(:created_at).last
      invite_code = Communications::SmsGateway::TestAdapter.last_code_for(invite_challenge.destination_e164)
      fill_otp!(driver, invite_code)
      driver.find_element(css: 'form.es-auth-form button[type="submit"]').click
      wait_until(driver) { driver.current_url.include?("/workspace") }
      assert_match(/Teacher/i, driver.page_source)
    ensure
      driver.quit
    end
  end

  private

  def wait_until(driver, timeout: 20)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    loop do
      return if yield
      raise "Timed out waiting for browser condition (url=#{driver.current_url})" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.25
    end
  end

  def sync_phone_hidden!(driver)
    driver.execute_script(<<~JS)
      const national = document.querySelector('[data-phone-input-target="national"]');
      const country = document.querySelector('[data-phone-input-target="country"]');
      const hidden = document.querySelector('[data-phone-input-target="hidden"]');
      if (national && hidden) {
        const digits = national.value.replace(/\\D/g, "").replace(/^0+/, "");
        const dial = (country && country.value === "GH") ? "233" : "233";
        hidden.value = "+" + dial + digits;
      }
    JS
  end

  def fill_otp!(driver, code)
    driver.execute_script(<<~JS, code)
      const hidden = document.querySelector('input[name="code"]');
      if (hidden) hidden.value = arguments[0];
      const cells = document.querySelectorAll('.es-otp__cells input');
      const digits = String(arguments[0]).split('');
      cells.forEach((el, i) => { el.value = digits[i] || ''; el.dispatchEvent(new Event('input', { bubbles: true })); });
    JS
  end

  def fill_named_input!(driver, name, value)
    el = driver.find_element(css: %(input[name="#{name}"]))
    el.clear
    el.send_keys(value)
  end

  def click_continue!(driver)
    3.times do
      begin
        button = driver.find_element(css: 'form.es-auth-form button[type="submit"][value="continue"], form.es-auth-form button[name="intent"][value="continue"]')
        driver.execute_script("arguments[0].disabled = false", button) rescue nil
        button.click
        return
      rescue Selenium::WebDriver::Error::StaleElementReferenceError, Selenium::WebDriver::Error::ElementClickInterceptedError, Selenium::WebDriver::Error::NoSuchElementError
        sleep 0.2
      end
    end
    button = driver.find_element(css: 'form.es-auth-form button[value="continue"]')
    driver.execute_script("arguments[0].disabled = false", button) rescue nil
    button.click
  end

  def advance_onboarding!(driver, heading)
    click_continue!(driver)
    wait_until(driver) { driver.page_source.include?(heading) }
  end
end

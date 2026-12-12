# frozen_string_literal: true

require "test_helper"
require "selenium-webdriver"
require "capybara/server"
require "tempfile"

class WorkspaceFinanceBrowserTest < ActiveSupport::TestCase
  test "owners configure finance and independent staff approve a posted opening balance" do
    graph = build_org_graph!
    school = graph[:school_a1]
    organisation = school.organisation
    maker, checker, accountant, outsider = [
      ["Finance Owner", "+233241200081", "school_owner"],
      ["Second Owner", "+233241200082", "school_owner"],
      ["Finance Accountant", "+233241200083", "school_administrator"],
      ["Unassigned Staff", "+233241200084", "teacher"]
    ].map do |name, phone, role|
      user = create_user!(name: name, phone: phone, phone_verified_at: Time.current)
      member = create_membership!(user: user, organisation: organisation, school: school, scope_type: "school", roles: [role])
      Auth::SessionManager.create_session!(user: user, membership: member)
    end
    SolutionEntitlement.create!(organisation: organisation, school: school, solution_key: "finance", status: "active", source: "test")
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application)
    server.boot
    @host = "http://#{server.host}:#{server.port}"
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless=new")
    options.add_argument("--window-size=1440,1000")
    @driver = Selenium::WebDriver.for(:chrome, options: options)
    @wait = Selenium::WebDriver::Wait.new(timeout: 12)

    sign_in(maker)
    go("/workspace/finance")
    expect_text("Open your accounting book")
    setup_name = @driver.find_element(css: "input[name='book[legal_name]']")
    setup_name.send_keys(:tab)
    assert_equal "book_country-trigger", @driver.switch_to.active_element.attribute("id")
    assert_equal "true", @driver.execute_script("return String(document.activeElement.matches(':focus-visible'))")
    capture("setup-desktop")
    [1280, 768, 390].each do |width|
      resize(width)
      assert_equal width, @driver.execute_script("return innerWidth")
      assert @driver.execute_script("return document.documentElement.scrollWidth <= innerWidth")
      capture("setup-#{width}")
    end
    resize(1440)
    click_css("[id$='financial_year_start_trigger']")
    click_css("[data-action='click->date-picker#today']")
    click_css("label[for='finance_use_template']")
    click_button("Create accounting book")
    expect_text("Accounting book created.")
    book = Finance::Book.for_school(school)
    assert_equal 8, book.accounts.count

    reveal("Add a ledger account")
    fill("account[code]", "1010")
    fill("account[name]", "Operating cash")
    click_button("Add ledger account")
    expect_text("Operating cash")
    cash = book.accounts.find_by!(code: "1010")
    reveal("Add a financial account")
    fill("treasury_account[name]", "Main cash office")
    choose("treasury_account_kind", "Cash office")
    choose("treasury_account_account_id", "1010 · Operating cash")
    choose("treasury_account_campus_id", school.campuses.first.display_name)
    click_button("Add financial account")
    expect_text("Main cash office")
    treasury = book.treasury_accounts.sole
    capture("finance-overview")

    click_link("Request access change")
    expect_text("Grant finance access")
    fill("finance_request[reason]", "Assign an independent journal reviewer")
    choose("finance_request_membership_id", "Finance Accountant · School")
    choose("finance_request_role", "Finance manager")
    fill("finance_request[approval_limit]", "500.00")
    click_button("Save draft")
    expect_text("Draft prepared.")
    click_button("Submit for review")
    expect_text("Awaiting independent review")
    grant_path = current_path
    capture("independent-review-required")

    sign_in(checker)
    go(grant_path)
    click_button("Request verification code")
    expect_text("A code has been requested")
    code = Communications::SmsGateway::TestAdapter.last_code_for("+233241200082")
    assert code.present?, "The test adapter did not issue a verification code"
    fill("otp_code", code)
    click_button("Approve")
    expect_text("Approved by Second Owner")
    confirm_button("Apply approved decision")
    expect_text("Applied")
    assert book.grants.current.exists?(membership_id: session_membership_id(accountant))
    capture("access-approved")

    sign_in(maker)
    go("/workspace/finance")
    click_link("Prepare opening balances")
    expect_text("Opening balances")
    fill("finance_request[reason]", "Opening cash confirmed against the signed statement")
    fill("finance_request[source_reference]", "opening-review-001")
    choose("finance_request_lines_0_account_id", "1010 · Operating cash")
    choose("finance_request_lines_1_account_id", "3000 · Opening fund balance")
    fill("finance_request[lines][0][amount]", "120.50")
    fill("finance_request[lines][1][amount]", "120.50")
    Tempfile.create(["synthetic-opening", ".pdf"]) do |file|
      file.binmode
      file.write("%PDF-1.4\n% Synthetic test evidence\n%%EOF\n")
      file.flush
      @driver.find_element(id: "finance_evidence").send_keys(file.path)
      click_button("Save draft")
      expect_text("Draft prepared.")
    end
    click_button("Submit for review")
    expect_text("Awaiting independent review")
    opening_path = current_path
    assert_empty @driver.find_elements(css: "button[value='approved']")

    sign_in(accountant)
    go(opening_path)
    expect_text("GHS 120.50")
    assert @driver.find_element(link_text: "Download supporting evidence").displayed?
    evidence_path = "#{opening_path}/evidence"
    assert_equal 200, browser_status(evidence_path)
    assert AuditEvent.exists?(action: "finance.evidence.downloaded", resource_id: opening_path.split("/").last)
    capture("owner-approval-details")
    resize(390)
    assert @driver.execute_script("return document.documentElement.scrollWidth <= innerWidth")
    region = @driver.find_element(css: "[role='region'][aria-label='Journal lines']")
    assert_equal "0", region.attribute("tabindex")
    capture("approval-mobile")
    resize(1440)
    click_button("Approve")
    expect_text("Approved by Finance Accountant")
    assert_empty book.journals
    confirm_button("Post approved journal")
    expect_text("Posted")
    independent_owner = Membership.find(session_membership_id(checker))
    book.grants.create!(membership: independent_owner, role: "custom", permissions: %w[read review periods.reopen], approval_limit_minor: 50_000)
    original = book.journals.posted.sole
    assert_equal 12_050, original.lines.find_by!(account_id: cash.id).amount_minor
    capture("opening-posted")

    click_link("Prepare reversal")
    expect_text("Journal reversal")
    fill("finance_request[reason]", "Reverse the isolated opening balance")
    click_button("Save draft")
    expect_text("Draft prepared.")
    click_button("Submit for review")
    expect_text("Awaiting independent review")
    reversal_path = current_path

    sign_in(checker)
    go(reversal_path)
    expect_text("Journal reversal")
    click_button("Approve")
    expect_text("Approved by Second Owner")
    confirm_button("Post approved journal")
    expect_text("Posted")
    assert book.journals.posted.exists?(reversal_of_id: original.id)
    assert_equal "opening-review-001", original.reload.source_reference
    capture("reversal-posted")

    sign_in(maker)
    go("/workspace/finance")
    click_link("Request closure")
    expect_text("Close financial period")
    fill("finance_request[reason]", "Reviewed balances for closure")
    click_button("Save draft")
    expect_text("Draft prepared.")
    click_button("Submit for review")
    expect_text("Awaiting independent review")
    close_path = current_path
    sign_in(accountant)
    go(close_path)
    click_button("Approve")
    expect_text("Approved by Finance Accountant")
    confirm_button("Apply approved decision")
    expect_text("Applied")
    assert book.periods.sole.closed
    go("/workspace/finance")
    assert @driver.find_element(link_text: "Request reopening").displayed?
    capture("period-closed")

    sign_in(maker)
    go("/workspace/finance")
    click_link("Request reopening")
    expect_text("Reopen financial period")
    fill("finance_request[reason]", "Approved correction to opening records")
    Tempfile.create(["synthetic-reopening", ".pdf"]) do |file|
      file.write("%PDF-1.4\n% Synthetic reopening evidence\n%%EOF\n")
      file.flush
      @driver.find_element(id: "finance_evidence").send_keys(file.path)
      click_button("Save draft")
      expect_text("Draft prepared.")
    end
    click_button("Submit for review")
    expect_text("Awaiting independent review")
    reopen_path = current_path
    sign_in(checker)
    go(reopen_path)
    click_button("Approve")
    expect_text("Approved by Second Owner")
    confirm_button("Apply approved decision")
    expect_text("Applied")
    assert_not book.periods.sole.closed
    capture("period-reopened")

    sign_in(outsider)
    assert_equal 403, browser_status(opening_path)
    assert_equal 403, browser_status(evidence_path)
    go(opening_path)
    refute_includes @driver.find_element(tag_name: "body").text, "GHS 120.50"

    # The read-only grant is isolated to one financial account and never opens the book.
    member = Membership.find(session_membership_id(outsider))
    book.grants.create!(membership: member, treasury_account: treasury, role: "custom", permissions: %w[treasury.read])
    go("/workspace/finance")
    expect_text("Main cash office")
    refute_includes @driver.find_element(tag_name: "body").text, "Chart of accounts"
    resize(390)
    assert @driver.execute_script("return document.documentElement.scrollWidth <= innerWidth")
    capture("account-scope-mobile")
    assert_equal 403, browser_status(opening_path)
    go(opening_path)
    refute_includes @driver.find_element(tag_name: "body").text, "GHS 120.50"
  rescue StandardError, Minitest::Assertion
    capture("failure") if @driver
    puts @driver&.find_element(tag_name: "body")&.text.to_s[0, 1700]
    raise
  ensure
    @driver&.quit
  end

  private

  def sign_in(auth)
    go("/up")
    @driver.manage.delete_all_cookies
    @driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: "/")
  end

  def session_membership_id(auth)
    auth.session.membership_id
  end

  def go(path)
    @driver.navigate.to("#{@host}#{path}")
  end

  def current_path
    URI(@driver.current_url).path
  end

  def browser_status(path)
    @driver.execute_async_script("fetch(arguments[0]).then(response => arguments[1](response.status)).catch(() => arguments[1](0))", path)
  end

  def resize(width)
    @driver.execute_cdp("Emulation.setDeviceMetricsOverride", width: width, height: 1000, deviceScaleFactor: 1, mobile: width < 600)
  end

  def capture(label)
    dir = ENV["FINANCE_BROWSER_EVIDENCE"]
    return if dir.blank?

    FileUtils.mkdir_p(dir)
    @driver.save_screenshot(File.join(dir, "#{label}.png"))
  end

  def expect_text(label)
    @wait.until { @driver.find_element(tag_name: "body").text.include?(label) }
  end

  def click_css(selector)
    element = @wait.until { @driver.find_elements(css: selector).find(&:displayed?) }
    @driver.execute_script("arguments[0].scrollIntoView({block: 'center'})", element)
    element.click
  end

  def click_button(label)
    target = @wait.until { @driver.find_elements(tag_name: "button").find { |element| element.displayed? && element.text == label } }
    @driver.execute_script("arguments[0].scrollIntoView({block: 'center'})", target)
    target.click
  end

  def click_link(label)
    link = @driver.find_element(link_text: label)
    @driver.execute_script("arguments[0].scrollIntoView({block: 'center'})", link)
    link.click
  end

  def fill(name, value)
    input = @driver.find_element(css: "input[name='#{name}']")
    @driver.execute_script("arguments[0].scrollIntoView({block: 'center'})", input)
    input.clear
    input.send_keys(value)
  end

  def choose(id, label)
    click_css("##{id}-trigger")
    option = @wait.until { @driver.find_elements(css: "[role='option']").find { |element| element.displayed? && element.text == label } }
    option.click
  end

  def reveal(label)
    summary = @driver.find_elements(tag_name: "summary").find { |element| element.text == label }
    @driver.execute_script("arguments[0].scrollIntoView({block: 'center'})", summary)
    summary.click
  end

  def confirm_button(label)
    click_button(label)
    click_css("[data-app-confirm-target='confirmButton']")
  end
end

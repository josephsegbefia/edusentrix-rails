require File.expand_path('test/test_helper', Dir.pwd)
require 'selenium-webdriver'
require 'capybara/server'

class ScheduleDesignCaptureTest < ActiveSupport::TestCase
  test 'new schedule rendered design and existing creation flow' do
    graph = build_org_graph!
    school = graph[:school_a1]
    owner = create_user!(name: 'Schedule Review Owner', email: 'schedule-design@example.test', email_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: school, scope_type: 'school', roles: %w[school_owner])
    auth = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Institutions::EducationLevelSeeder.seed_for_school!(school)
    Capybara.server = :puma, { Silent: true }
    server = Capybara::Server.new(Rails.application); server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument('--headless=new'); options.add_argument('--disable-gpu')
    driver = Selenium::WebDriver.for(:chrome, options: options)
    wait = Selenium::WebDriver::Wait.new(timeout: 15)
    output = Rails.root.join('docs/acceptance/school-week-new-schedule-design')
    host = "http://#{server.host}:#{server.port}"
    mode = ENV.fetch('SCHEDULE_DESIGN_CAPTURE', 'after')
    evidence = []
    capture_state = lambda do |filename|
      driver.execute_async_script('document.fonts.ready.then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))')
      driver.save_screenshot(output.join(filename))
    end
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name: Auth::SessionManager::COOKIE_NAME, value: auth.raw_token, path: '/')
      driver.navigate.to("#{host}/workspace/school_week/schedules/new")
      wait.until { driver.find_elements(id: 'schedule_name').any? }
      { wide: [1920,1080], desktop: [1440,1000], laptop: [1280,900], tablet: [768,1024], mobile: [390,844] }.each do |label, size|
        driver.execute_cdp('Emulation.setDeviceMetricsOverride', width: size[0], height: size[1], deviceScaleFactor: 1, mobile: size[0] < 600)
        driver.execute_cdp('Emulation.setEmulatedMedia', features: [{name:'prefers-reduced-motion',value:'reduce'}])
        driver.execute_script('window.scrollTo(0,0)')
        driver.execute_async_script('document.fonts.ready.then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))')
        dimensions = driver.execute_script('return {width:innerWidth,height:document.documentElement.scrollHeight,overflow:document.documentElement.scrollWidth>innerWidth}')
        bounds = driver.execute_script("const page=document.querySelector('.es-schedule-create'),main=document.querySelector('.es-app-content'),p=page.getBoundingClientRect(),m=main.getBoundingClientRect(),style=getComputedStyle(main);return {left:p.left,right:p.right,expectedLeft:m.left+parseFloat(style.paddingLeft),expectedRight:m.right-parseFloat(style.paddingRight)}")
        assert_in_delta bounds['expectedLeft'], bounds['left'], 1
        assert_in_delta bounds['expectedRight'], bounds['right'], 1
        shot = driver.execute_cdp('Page.captureScreenshot', captureBeyondViewport: true, clip: {x:0,y:0,width:dimensions['width'],height:dimensions['height'],scale:1})
        path = "#{mode}-#{label}.png"
        File.binwrite(output.join(path), Base64.decode64(shot.fetch('data')))
        driver.find_element(css: '.es-schedule-create__days').save_screenshot(output.join("days-#{label}.png"))
        evidence << {viewport: "#{size[0]}x#{size[1]}", artifact: path, overflow: dimensions['overflow'], bounds: bounds}
        refute dimensions['overflow'] if mode == 'after'
      end
      if mode == 'after'
        saturday = driver.find_element(css: 'input[name="schedule[weekdays][]"][value="6"]')
        day_card = driver.find_element(css: "label[for='#{saturday.attribute('id')}']")
        day_card.click
        assert saturday.selected?
        driver.action.send_keys(:space).perform
        refute saturday.selected?
        driver.execute_cdp('Emulation.setDeviceMetricsOverride', width:1440,height:1000,deviceScaleFactor:1,mobile:false)
        name = driver.find_element(id:'schedule_name'); name.clear; name.send_keys('Primary regular school day')
        driver.action.send_keys(:tab).perform
        assert driver.switch_to.active_element.displayed?
        missing_labels = driver.execute_script("return Array.from(document.querySelectorAll('.es-schedule-create input:not([type=hidden]):not([aria-hidden=true]), .es-schedule-create select:not([aria-hidden=true])')).filter(el=>!el.labels?.length && !el.getAttribute('aria-label')).map(el=>el.name)")
        assert_empty missing_labels
        capture_state.call('keyboard-focus.png')
        driver.find_element(css:'label[for="schedule_all_levels"]').click
        wait.until { !driver.find_element(css:'[data-daily-schedule-editor-target="preview"]').text.include?('Choose which education levels') }
        transition = driver.find_element(id: 'schedule_transition_minutes')
        transition.clear; transition.send_keys('5'); transition.send_keys(:tab)
        wait.until { driver.find_element(css: '[data-daily-schedule-editor-target="preview"]').text.include?('Between lessons') }
        capture_state.call('preview-with-transitions-desktop.png')
        driver.execute_cdp('Emulation.setDeviceMetricsOverride', width:390,height:844,deviceScaleFactor:1,mobile:true)
        assert driver.execute_script("const p=document.querySelector('.es-schedule-create__preview-card');return p.scrollWidth<=p.clientWidth+1")
        driver.execute_script('window.scrollTo(0,0)')
        bounds = driver.execute_script("const r=document.querySelector('.es-schedule-create__preview-card').getBoundingClientRect();return{x:r.left+scrollX,y:r.top+scrollY,width:r.width,height:r.height,scale:1}")
        shot = driver.execute_cdp('Page.captureScreenshot', captureBeyondViewport:true, clip:bounds)
        File.binwrite(output.join('preview-with-transitions-mobile.png'), Base64.decode64(shot.fetch('data')))
        driver.execute_cdp('Emulation.setDeviceMetricsOverride', width:1440,height:1000,deviceScaleFactor:1,mobile:false)
        transition.clear; transition.send_keys('0'); transition.send_keys(:tab)
        flexible = driver.find_element(css:'input[name="schedule[approach]"][value="flexible"]')
        driver.find_element(css:"label[for='#{flexible.attribute('id')}']").click
        wait.until { !driver.find_element(css:'[data-daily-schedule-editor-target="structuredFields"]').displayed? }
        wait.until { driver.find_element(css:'[data-daily-schedule-editor-target="preview"]').text.include?('Available') }
        driver.find_element(css: '.es-schedule-create__preview-card').save_screenshot(output.join('preview-flexible.png'))
        regular = driver.find_element(css:'input[name="schedule[approach]"][value="structured"]')
        driver.find_element(css:"label[for='#{regular.attribute('id')}']").click
        wait.until { driver.find_element(css:'[data-daily-schedule-editor-target="structuredFields"]').displayed? }
        driver.execute_script(<<~JS)
          window.__scheduleDesignFetch = window.fetch.bind(window);
          window.fetch = (...args) => window.__scheduleDesignFetch(...args).then(response => String(args[0]).includes('/schedules/preview') ? new Promise(resolve => setTimeout(()=>resolve(response), 500)) : response);
        JS
        assert driver.find_elements(css: '.es-schedule-create__timeline .es-schedule-timeline__item').any?
        capture_state.call('loading-preview-retains-content.png')
        end_time = driver.find_element(css:'input[name="schedule[teaching_ends_at]"]')
        end_time.clear; end_time.send_keys('07:00'); end_time.send_keys(:tab)
        wait.until { driver.find_element(css:'[data-daily-schedule-editor-target="preview"]').text.match?(/close after it opens/i) }
        capture_state.call('invalid-time.png')
        end_time.clear; end_time.send_keys('14:30'); end_time.send_keys(:tab)
        wait.until { !driver.find_element(css:'[data-daily-schedule-editor-target="preview"]').text.match?(/close after it opens/i) }
        capture_state.call('corrected-time.png')
        driver.find_element(css:'[data-daily-schedule-editor-target="save"]').click
        wait.until { driver.current_url.include?('/routines/') && driver.current_url.end_with?('/edit') }
        routine = SchedulingRoutine.for_school(school).find_by!(name:'Primary regular school day')
        capture_state.call('created-draft-editor.png')
        assert_equal 'draft', routine.status
        assert_equal 40, routine.ordinary_lesson_minutes
        assert_empty driver.logs.get(:browser).select { |entry| entry.level == 'SEVERE' }
      end
      File.write(output.join("#{mode}-evidence.json"), JSON.pretty_generate(evidence))
    rescue StandardError, Minitest::Assertion
      driver.save_screenshot(output.join("#{mode}-failure.png"))
      puts driver.find_element(css:'main').text[0,1300]
      raise
    ensure
      driver.quit
    end
  end
end

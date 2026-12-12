require File.expand_path('test/test_helper', Dir.pwd)
require 'selenium-webdriver'
require 'capybara/server'

class SchoolWeekPagesReviewTest < ActiveSupport::TestCase
  test 'review school week pages and responsive layouts' do
    graph = build_org_graph!
    school = graph[:school_a1]
    owner = create_user!(name: 'Schedule Design Owner', email: 'week-review@example.test', email_verified_at: Time.current)
    membership = create_membership!(user: owner, organisation: graph[:org_a], school: school, scope_type: 'school', roles: %w[school_owner])
    auth = Auth::SessionManager.create_session!(user: owner, membership: membership)
    Institutions::EducationLevelSeeder.seed_for_school!(school)
    doc = Scheduling::EditorDocument.from_hash('name'=>'Primary school day', 'approach'=>'structured', 'all_levels'=>true, 'weekdays'=>[1,2,3,4,5], 'operating_days'=>[1,2,3,4,5], 'opens_at'=>'08:00', 'closes_at'=>'14:30', 'teaching_starts_at'=>'08:00', 'teaching_ends_at'=>'14:30', 'ordinary_lesson_minutes'=>40, 'transition_minutes'=>0)
    factory = Scheduling::RoutineFactory.new(school: school, actor: owner)
    active = factory.create_draft!(doc)
    Scheduling::RoutineLifecycle.new(routine: active, actor: owner).confirm!
    routine = factory.create_draft!(doc.merge('name'=>'Primary and junior secondary — regular school day', 'activities'=>[{'id'=>'review-break', 'classification'=>'break', 'label'=>'Morning break', 'placement_rule'=>'relative_after_period', 'after_period'=>2, 'duration_minutes'=>20}]))
    flow = Scheduling::AdaptiveFlow.new(school: school, actor: owner)
    draft = flow.resume_or_start!
    {'q.approach'=>'structured', 'q.scope'=>{'all_levels'=>true, 'education_level_ids'=>[]}, 'q.operating_days'=>[1,2,3,4,5], 'q.group_weekdays'=>[1,2,3,4,5], 'q.routine_name'=>'Recovered primary school day'}.each do |question,value|
      draft.reload
      flow.answer!(draft, question: question, value: value) unless flow.skip?(draft,question)
    end
    draft.update!(current_question:'q.opens_closes')
    Capybara.server = :puma, {Silent:true}
    server = Capybara::Server.new(Rails.application); server.boot
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument('--headless=new'); options.add_argument('--disable-gpu')
    driver = Selenium::WebDriver.for(:chrome, options:options)
    wait = Selenium::WebDriver::Wait.new(timeout:20)
    output = Rails.root.join('docs/acceptance/school-week-pages-design'); FileUtils.mkdir_p(output)
    host = "http://#{server.host}:#{server.port}"
    mode = ENV.fetch('WEEK_REVIEW','after')
    evidence=[]
    routes = {
      'overview-daily'=>['/workspace/school_week', '.es-school-week-hub'],
      'overview-weekly'=>['/workspace/school_week?tab=weekly', '.es-school-week-hub'],
      'editor-daily'=>["/workspace/school_week/routines/#{routine.id}/edit", '.es-daily-editor'],
      'editor-weekly'=>["/workspace/school_week/routines/#{routine.id}/edit?tab=weekly", '.es-daily-editor'],
      'summary'=>["/workspace/school_week/routines/#{routine.id}", '.es-school-week-routine-show'],
      'recovery'=>['/workspace/school_week/setup', '.es-school-week-setup']
    }
    sizes = mode=='before' ? [[1440,1000],[390,844]] : [[1920,1080],[1440,1000],[1280,900],[768,1024],[390,844]]
    begin
      driver.navigate.to("#{host}/up")
      driver.manage.add_cookie(name:Auth::SessionManager::COOKIE_NAME,value:auth.raw_token,path:'/')
      routes.each do |name,(path,selector)|
        driver.navigate.to("#{host}#{path}")
        wait.until { driver.find_elements(css:selector).any? }
        sizes.each do |width,height|
          driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:width,height:height,deviceScaleFactor:1,mobile:width<600)
          driver.execute_cdp('Emulation.setEmulatedMedia',features:[{name:'prefers-reduced-motion',value:'reduce'}])
          driver.execute_script('window.scrollTo(0,0)')
          driver.execute_async_script('document.fonts.ready.then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))')
          bounds=driver.execute_script("const p=document.querySelector(arguments[0]).getBoundingClientRect(),m=document.querySelector('.es-app-content'),r=m.getBoundingClientRect(),s=getComputedStyle(m);return {left:p.left,right:p.right,expectedLeft:r.left+parseFloat(s.paddingLeft),expectedRight:r.right-parseFloat(s.paddingRight),overflow:document.documentElement.scrollWidth>innerWidth,height:document.documentElement.scrollHeight}",selector)
          if mode=='after'
            refute bounds['overflow'], "#{name} #{width} overflows"
            assert_in_delta bounds['left'],bounds['expectedLeft'],1,"#{name} left edge"
            assert_in_delta bounds['right'],bounds['expectedRight'],1,"#{name} right edge"
            assert_equal 1, driver.find_elements(css:'main h1').size, "#{name} has one page heading"
          end
          artifact="#{mode}-#{name}-#{width}.png"
          shot=driver.execute_cdp('Page.captureScreenshot',captureBeyondViewport:true,clip:{x:0,y:0,width:width,height:bounds['height'],scale:1})
          File.binwrite(output.join(artifact),Base64.decode64(shot.fetch('data')))
          evidence << {page:name,viewport:"#{width}x#{height}",artifact:artifact,bounds:bounds}
        end
      end
      File.write(output.join("#{mode}-rendered.json"),JSON.pretty_generate(evidence))
      if mode=='after'
        exercise_editor(driver,wait,host,routine,output)
        exercise_recovery(driver,wait,host,draft,output)
        exercise_states(driver,wait,host,graph,school,owner,factory,output)
        errors=driver.logs.get(:browser).select { |entry| entry.level=='SEVERE' && !entry.message.include?('favicon') }
        assert_empty errors
      end
    rescue StandardError, Minitest::Assertion
      driver.save_screenshot(output.join("#{mode}-failure.png"))
      puts driver.find_element(css:'main').text[0,1500]
      raise
    ensure
      driver.quit
    end
  end

  def exercise_editor(driver,wait,host,routine,output)
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:1440,height:1000,deviceScaleFactor:1,mobile:false)
    driver.navigate.to("#{host}/workspace/school_week/routines/#{routine.id}/edit")
    wait.until { driver.find_elements(css:'.es-daily-editor__tools').any? }
    initial = driver.find_elements(css:'.es-schedule-timeline__item--break').size
    driver.find_element(css:'[data-action="daily-schedule-editor#addBreak"]').click
    wait.until { driver.find_elements(css:'.es-schedule-timeline__item--break').size==initial+1 }
    driver.find_element(css:'[data-action="daily-schedule-editor#undo"]').click
    wait.until { driver.find_elements(css:'.es-schedule-timeline__item--break').size==initial }
    driver.find_element(css:'[data-action="daily-schedule-editor#redo"]').click
    wait.until { driver.find_elements(css:'.es-schedule-timeline__item--break').size==initial+1 }
    assert_equal initial+1,driver.find_elements(css:'.es-schedule-timeline__item--break').size
    assert_equal %w[1 2 3 4 5],driver.find_elements(css:'input[name="schedule[weekdays][]"]').map { |field| field.attribute('value') }

    selects=driver.find_elements(css:'[data-daily-schedule-editor-target="periodSelect"]')
    selects.first.send_keys(:space)
    assert selects.first.selected?
    selects[1].click
    click(driver,'[data-daily-schedule-editor-target="combineBtn"]')
    wait.until { JSON.parse(driver.find_element(css:'[name="combined_units_json"]').attribute('value')).any? }
    assert_equal [[1,2]],JSON.parse(driver.find_element(css:'[name="combined_units_json"]').attribute('value'))
    wait.until { driver.find_elements(css:'[data-daily-schedule-editor-target="periodSelect"]').size==selects.size-1 }

    click(driver,'[data-action="click->dialog#open"]')
    wait.until { driver.find_elements(css:'[role="dialog"]').any?(&:displayed?) }
    dialog=driver.find_elements(css:'[role="dialog"]').find(&:displayed?)
    assert dialog.displayed?
    input=driver.find_element(css:'input[name="activity_type"][value="reading"]')
    driver.find_element(css:"label[for='#{input.attribute('id')}']").click
    driver.find_element(id:'activity_label').send_keys('Quiet reading and reflection')
    capture(driver,output,'activity-dialog-desktop.png')
    driver.action.send_keys(:escape).perform
    wait.until { !driver.find_elements(css:'[role="dialog"]').any?(&:displayed?) }
    assert_equal 'click->dialog#open',driver.switch_to.active_element.attribute('data-action')
    driver.action.send_keys(:enter).perform
    wait.until { driver.find_elements(css:'[role="dialog"]').any?(&:displayed?) }
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:390,height:844,deviceScaleFactor:1,mobile:true)
    assert driver.execute_script('return document.documentElement.scrollWidth<=innerWidth')
    capture(driver,output,'activity-dialog-mobile.png')
    click(driver,'[data-action="daily-schedule-editor#commitActivity"]')
    wait.until { driver.find_element(id:'school-week-editor-preview').text.include?('Quiet reading and reflection') }
    wait.until { !driver.find_elements(css:'[role="dialog"]').any?(&:displayed?) }
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:1440,height:1000,deviceScaleFactor:1,mobile:false)
    click(driver,'[data-action="daily-schedule-editor#openSettings"]')
    assert_equal 'schedule[teaching_starts_at]',driver.switch_to.active_element.attribute('name')
    driver.execute_script("window.__weekReviewFetch=window.fetch.bind(window);window.fetch=(...args)=>window.__weekReviewFetch(...args).then(response=>String(args[0]).includes('/preview')?new Promise(resolve=>setTimeout(()=>resolve(response),600)):response)")
    set_value(driver,'schedule[teaching_ends_at]','07:00')
    assert driver.find_element(id:'school-week-editor-preview').text.include?('Quiet reading and reflection')
    capture(driver,output,'editor-loading-retains-plan.png')
    wait.until { driver.find_element(id:'school-week-editor-preview').text.match?(/close after it opens/i) }
    capture(driver,output,'editor-invalid-time.png')
    driver.execute_script('window.fetch=window.__weekReviewFetch')
    set_value(driver,'schedule[teaching_ends_at]','14:30')
    wait.until { !driver.find_element(id:'school-week-editor-preview').text.match?(/close after it opens/i) }
    wait.until { driver.find_element(id:'school-week-editor-preview').text.include?('Quiet reading and reflection') }
    click(driver,'button[name="commit"][value="save"]')
    wait.until { driver.find_element(css:'main').text.include?('Schedule saved as draft.') }
    assert_equal 'draft',routine.reload.status
    assert routine.intervals.where(label:'Quiet reading and reflection').exists?
    assert_equal [[1,2]],routine.metadata.dig('editor_document','combined_units')
    assert_equal [1,2,3,4,5],routine.metadata.dig('editor_document','weekdays')
    capture(driver,output,'editor-saved-draft.png')

    driver.find_element(link_text:'Weekly view').click
    wait.until { driver.find_elements(css:'.es-week-schedule__chip').size==5 }
    assert_equal 5,driver.find_elements(css:'.es-week-schedule__chip').size
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:390,height:844,deviceScaleFactor:1,mobile:true)
    region=driver.find_element(css:'.es-week-design__scroll')
    driver.execute_script('arguments[0].focus()',region)
    driver.action.send_keys(:arrow_right).perform
    wait.until { driver.execute_script('return arguments[0].scrollLeft',region).positive? }
    assert driver.execute_script('return arguments[0].scrollLeft',region).positive?
    capture(driver,output,'weekly-keyboard-scroll.png')
    set_value(driver,'teaching_ends_at','12:00')
    driver.find_element(css:'input[type="submit"]').click
    wait.until { driver.current_url.include?('/edit') && !driver.current_url.include?(routine.id) }
    exception=SchedulingRoutine.find_by!(name:"#{routine.name} — Friday")
    assert_equal 'draft',exception.status
    assert_equal '12:00',exception.teaching_ends_at_local
    capture(driver,output,'friday-exception-draft.png')
  end

  def exercise_recovery(driver,wait,host,draft,output)
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:390,height:844,deviceScaleFactor:1,mobile:true)
    driver.navigate.to("#{host}/workspace/school_week/setup")
    wait.until { driver.find_elements(css:'input[name="opens_at"]').any? }
    set_value(driver,'opens_at','07:00')
    set_value(driver,'closes_at','06:00')
    wait.until { !driver.find_element(css:'[data-school-week-setup-target="continue"]').enabled? }
    wait.until { driver.find_element(id:'school-week-preview').text.include?('Fix the current answer') }
    assert_equal 1,driver.find_elements(id:'school-week-preview').size
    capture(driver,output,'recovery-invalid-mobile.png')
    set_value(driver,'closes_at','15:30')
    wait.until { driver.find_element(css:'[data-school-week-setup-target="continue"]').enabled? }
    wait.until { driver.find_element(id:'school-week-preview').text.include?('15:30') }
    capture(driver,output,'recovery-live-mobile.png')
    driver.find_element(css:'[data-school-week-setup-target="continue"]').click
    wait.until { driver.find_element(css:'input[name="question"]').attribute('value')!='q.opens_closes' }
    assert_equal({'opens_at'=>'07:00','closes_at'=>'15:30'},draft.reload.answers.dig('q.opens_closes','value'))
    capture(driver,output,'recovery-continued.png')
    driver.find_element(css:'.es-page-header__actions .button_to button').click
    wait.until { driver.current_url.include?('/routines/') && driver.current_url.include?('/edit') }
    assert driver.find_element(css:'main').text.include?('Recovered primary school day')
    capture(driver,output,'recovered-visual-editor.png')
  end

  def set_value(driver,name,value)
    field=driver.find_element(css:"input[name='#{name}']")
    driver.execute_script("arguments[0].value=arguments[1];arguments[0].dispatchEvent(new Event('input',{bubbles:true}));arguments[0].dispatchEvent(new Event('change',{bubbles:true}));arguments[0].blur()",field,value)
  end

  def capture(driver,output,filename)
    driver.execute_async_script('document.fonts.ready.then(()=>requestAnimationFrame(()=>requestAnimationFrame(arguments[0])))')
    driver.save_screenshot(output.join(filename))
  end

  def click(driver,selector)
    button=driver.find_element(css:selector)
    driver.execute_script('arguments[0].scrollIntoView({block:"center",behavior:"instant"})',button)
    button.click
  end

  def exercise_states(driver,wait,host,graph,school,owner,factory,output)
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:1440,height:1000,deviceScaleFactor:1,mobile:false)
    flexible=factory.create_draft!(Scheduling::EditorDocument.blank('name'=>'Early years flexible learning', 'approach'=>'flexible', 'all_levels'=>true, 'opens_at'=>'08:00', 'closes_at'=>'14:30'))
    driver.navigate.to("#{host}/workspace/school_week/routines/#{flexible.id}/edit")
    wait.until { driver.find_elements(css:'.es-daily-editor').any? }
    assert_includes driver.find_element(css:'.es-week-plan-summary').text,'Teaching window'
    assert_empty driver.find_elements(id:'editor_lesson_minutes')
    labels=driver.execute_script("return Array.from(document.querySelectorAll('.es-week-design input:not([type=hidden]):not([aria-hidden=true])')).filter(el=>el.getClientRects().length && !el.labels?.length && !el.getAttribute('aria-label')).map(el=>el.name)")
    assert_empty labels
    capture(driver,output,'flexible-editor.png')
    driver.navigate.to("#{host}/workspace/school_week?routine_id=#{flexible.id}&day_group=weekend")
    wait.until { driver.find_element(css:'main').text.include?('No school on these days') }
    refute driver.find_element(css:'.es-school-week-hub__panel').text.include?('Period 1')
    capture(driver,output,'non-operating-days.png')

    viewer=create_user!(name:'Schedule Reader',email:'schedule-reader@example.test',email_verified_at:Time.current)
    membership=create_membership!(user:viewer,organisation:graph[:org_a],school:school,scope_type:'school',roles:%w[teacher])
    membership.permission_overrides.create!(permission_key:'scheduling.week.read',effect:'grant')
    auth=Auth::SessionManager.create_session!(user:viewer,membership:membership)
    driver.manage.add_cookie(name:Auth::SessionManager::COOKIE_NAME,value:auth.raw_token,path:'/')
    driver.navigate.to("#{host}/workspace/school_week")
    wait.until { driver.find_elements(css:'.es-school-week-hub').any? }
    main=driver.find_element(css:'main').text
    refute main.include?('New schedule')
    refute main.include?('Copy to edit')
    assert_empty driver.find_elements(css:'a[href$="/edit"]')
    click(driver,'[data-controller="action-menu"] button')
    refute driver.find_element(css:'main').text.include?('Open editor')
    capture(driver,output,'read-only-overview.png')

    other=graph[:school_a2]
    other_membership=create_membership!(user:owner,organisation:graph[:org_a],school:other,scope_type:'school',roles:%w[school_owner])
    auth=Auth::SessionManager.create_session!(user:owner,membership:other_membership)
    driver.manage.add_cookie(name:Auth::SessionManager::COOKIE_NAME,value:auth.raw_token,path:'/')
    driver.navigate.to("#{host}/workspace/school_week")
    wait.until { driver.find_elements(css:'.es-school-week-empty').any? }
    assert driver.find_element(css:'main').text.include?('Build your school day')
    capture(driver,output,'empty-overview-desktop.png')
    driver.execute_cdp('Emulation.setDeviceMetricsOverride',width:390,height:844,deviceScaleFactor:1,mobile:true)
    refute driver.execute_script('return document.documentElement.scrollWidth>innerWidth')
    capture(driver,output,'empty-overview-mobile.png')
  end
end

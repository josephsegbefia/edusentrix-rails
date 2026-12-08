# frozen_string_literal: true

module MarketingHelper
  def marketing_canonical_url(path = request.path)
    host = ENV["EDUSENTRIX_PUBLIC_HOST"].presence || request.base_url
    "#{host.to_s.chomp("/")}#{path}"
  end

  def marketing_illustration(name, **options)
    path = "marketing/illustrations/#{name}.webp"
    defaults = {
      loading: "lazy",
      decoding: "async",
      class: "es-mkt-illust"
    }
    image_tag(path, defaults.merge(options))
  end

  def marketing_solutions
    [
      {
        key: "finance",
        name: "Finance",
        icon: "wallet",
        illustration: "finance",
        blurb: "See fees collected, balances outstanding and where school money is going.",
        preview: "Clear collections progress and outstanding balances for bursars and owners."
      },
      {
        key: "timetable",
        name: "Timetable",
        icon: "calendar",
        illustration: "timetable",
        blurb: "Build school days with fewer clashes and clearer schedules.",
        preview: "Schedules that stay organized for teachers and classes."
      },
      {
        key: "academics",
        name: "Academics",
        icon: "graduation-cap",
        illustration: "academics",
        blurb: "Bring assessments, results and student progress into one place.",
        preview: "Progress views that help educators act earlier."
      },
      {
        key: "connect",
        name: "Connect",
        icon: "users",
        illustration: "connect",
        blurb: "Keep schools, educators and families informed without endless chasing.",
        preview: "Announcements and updates that help families stay close."
      },
      {
        key: "admissions",
        name: "Admissions",
        icon: "user-plus",
        illustration: "admissions",
        blurb: "Welcome new learners with a calmer application journey.",
        preview: "Application pipelines that feel ordered, not overwhelming."
      },
      {
        key: "attendance",
        name: "Attendance",
        icon: "clipboard-check",
        illustration: "attendance",
        blurb: "Understand who is present and who may need attention.",
        preview: "Daily presence signals with early attention cues."
      }
    ]
  end

  def marketing_benefits
    [
      {
        title: "Give your teachers their time back",
        body: "Reduce repetitive admin so educators can focus on teaching.",
        icon: "book-open",
        illustration: "timetable"
      },
      {
        title: "Know where every payment goes",
        body: "Bring fee visibility and financial clarity into everyday school leadership.",
        icon: "wallet",
        illustration: "finance"
      },
      {
        title: "Bring parents closer",
        body: "Share the updates families need without scattered messages.",
        icon: "users",
        illustration: "connect"
      },
      {
        title: "Lead with confidence",
        body: "See what is happening across your school with calmer oversight.",
        icon: "building",
        illustration: "leadership"
      }
    ]
  end

  def marketing_personas
    [
      {
        id: "owner",
        label: "School Owner",
        icon: "building",
        title: "See the whole school clearly",
        subtitle: "A calm overview for leaders who need multi-campus clarity.",
        metrics: [
          { label: "Campuses", value: "3", hint: "Active" },
          { label: "Collection", value: "86%", hint: "This term" },
          { label: "Attendance", value: "94%", hint: "This week" }
        ],
        points: [
          { icon: "layers", text: "Performance overview across campuses" },
          { icon: "wallet", text: "Financial visibility without spreadsheet hunting" },
          { icon: "clipboard-check", text: "Attendance and engagement insights" },
          { icon: "building", text: "Multi-school leadership view" }
        ],
        activity: [
          { title: "Ridge campus fees trending up", meta: "Finance · Today" },
          { title: "2 schools need staffing review", meta: "People · Yesterday" }
        ]
      },
      {
        id: "admin",
        label: "Administrator",
        icon: "settings",
        title: "Keep daily operations moving",
        subtitle: "Records, staff and admissions without the chaos.",
        metrics: [
          { label: "Students", value: "842", hint: "Enrolled" },
          { label: "Staff", value: "61", hint: "Active" },
          { label: "Admissions", value: "18", hint: "In review" }
        ],
        points: [
          { icon: "users", text: "Student records in one place" },
          { icon: "user", text: "Staff management essentials" },
          { icon: "user-plus", text: "Admissions activity at a glance" },
          { icon: "layers", text: "Fewer handoffs between tools" }
        ],
        activity: [
          { title: "12 new admission applications", meta: "Admissions · Today" },
          { title: "Staff roster updated for JHS", meta: "People · Today" }
        ]
      },
      {
        id: "teacher",
        label: "Teacher",
        icon: "book-open",
        title: "Focus on teaching, not paperwork",
        subtitle: "Class tools that respect teaching time.",
        metrics: [
          { label: "Classes", value: "5", hint: "Today" },
          { label: "Present", value: "96%", hint: "JHS 2A" },
          { label: "Tasks", value: "4", hint: "Due soon" }
        ],
        points: [
          { icon: "calendar", text: "Class schedule that stays current" },
          { icon: "clipboard-check", text: "Attendance without friction" },
          { icon: "graduation-cap", text: "Assessment tasks and follow-ups" },
          { icon: "list", text: "Clear teaching responsibilities" }
        ],
        activity: [
          { title: "Science practical — Period 3", meta: "Schedule · Today" },
          { title: "Mark homework for JHS 2A", meta: "Assessments · Due" }
        ]
      },
      {
        id: "bursar",
        label: "Bursar",
        icon: "wallet",
        title: "Fees and cashflow you can trust",
        subtitle: "Collections and balances without late-night spreadsheets.",
        metrics: [
          { label: "Collected", value: "GHS 84k", hint: "This week" },
          { label: "Outstanding", value: "GHS 12k", hint: "Follow-up" },
          { label: "Reconciled", value: "97%", hint: "Payments" }
        ],
        points: [
          { icon: "wallet", text: "Fee collections progress" },
          { icon: "users", text: "Outstanding balances by family" },
          { icon: "check", text: "Payment reconciliation cues" },
          { icon: "table", text: "Financial summaries for leaders" }
        ],
        activity: [
          { title: "Mobile money batch reconciled", meta: "Payments · Today" },
          { title: "12 families with balances due", meta: "Collections · Today" }
        ]
      },
      {
        id: "parent",
        label: "Parent",
        icon: "heart",
        title: "Stay close to your child’s school life",
        subtitle: "Progress, announcements and fees — clearly presented.",
        metrics: [
          { label: "Progress", value: "On track", hint: "This term" },
          { label: "Attendance", value: "Present", hint: "Today" },
          { label: "Fees", value: "Settled", hint: "Current" }
        ],
        points: [
          { icon: "graduation-cap", text: "Academic progress highlights" },
          { icon: "info", text: "School announcements" },
          { icon: "wallet", text: "Fee information, clearly presented" },
          { icon: "clipboard-check", text: "Attendance awareness" }
        ],
        activity: [
          { title: "New science project announced", meta: "Classroom · Today" },
          { title: "Term fee receipt available", meta: "Finance · This week" }
        ]
      }
    ]
  end

  def marketing_faqs
    [
      {
        q: "What is EduSentrix?",
        a: "EduSentrix is a school management workspace that helps school owners, administrators, teachers and finance teams run everyday operations with less friction."
      },
      {
        q: "Do we have to use every solution?",
        a: "No. Start with the solution your school needs most, then add more when you are ready."
      },
      {
        q: "Can we use EduSentrix for multiple schools?",
        a: "Yes — multi-school leadership is part of the product direction for school owners."
      },
      {
        q: "Do parents need an app?",
        a: "Parents will connect through Konect over time. App availability continues to expand as the product matures."
      },
      {
        q: "Can we migrate existing school records?",
        a: "Migration support is planned carefully. During early access we will discuss your current records and the safest path forward."
      },
      {
        q: "How is school information protected?",
        a: "Protecting school information is a core design priority. We do not claim certifications that have not been completed."
      },
      {
        q: "How much does EduSentrix cost?",
        a: "Pricing will be shared during early-access conversations so we can match options to your school’s stage."
      },
      {
        q: "Can we see a demonstration first?",
        a: "Yes. Request a demo and tell us which solution matters most — we will follow up from your enquiry."
      }
    ]
  end
end

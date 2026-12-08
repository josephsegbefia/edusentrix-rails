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
    Marketing::SolutionCatalogue.all.map do |entry|
      {
        key: entry.slug,
        name: entry.name,
        icon: entry.icon,
        illustration: entry.illustration,
        accent: entry.accent,
        blurb: short_solution_blurb(entry),
        headline: entry.headline.split(".").first.to_s.strip,
        preview: entry.outcomes.first,
        highlights: entry.outcomes.first(3),
        path: solution_path(entry.slug)
      }
    end
  end

  def short_solution_blurb(entry)
    {
      "finance" => "See fees collected, balances outstanding and where school money is going.",
      "timetable" => "Build school days with fewer clashes and clearer schedules.",
      "academics" => "Bring assessments, results and student progress into one place.",
      "connect" => "Keep schools, educators and families informed without endless chasing.",
      "admissions" => "Welcome new learners with a calmer application journey.",
      "attendance" => "Understand who is present and who may need attention."
    }[entry.slug] || entry.support
  end

  def marketing_solution_path_for(name_or_slug)
    slug = Marketing::SolutionCatalogue.enquiry_name_for(name_or_slug)&.downcase ||
           Marketing::SolutionCatalogue.find(name_or_slug)&.slug
    slug ? solution_path(slug) : solutions_path
  end

  def marketing_benefits
    [
      {
        title: "Give your teachers their time back",
        body: "Reduce repetitive admin so educators can focus on teaching.",
        icon: "book-open",
        illustration: "timetable",
        alt: "Illustration of a teacher reviewing a clear school schedule"
      },
      {
        title: "Know where every payment goes",
        body: "Bring fee visibility and financial clarity into everyday school leadership.",
        icon: "wallet",
        illustration: "finance",
        alt: "Illustration of a bursar reviewing school fee collections"
      },
      {
        title: "Bring parents closer",
        body: "Share the updates families need without scattered messages.",
        icon: "users",
        illustration: "connect",
        alt: "Illustration of parents and educators staying connected"
      },
      {
        title: "Lead with confidence",
        body: "See what is happening across your school with calmer oversight.",
        icon: "building",
        illustration: "leadership",
        alt: "Illustration of a confident school leader"
      }
    ]
  end

  def marketing_personas
    [
      {
        id: "owner",
        label: "School Owner",
        icon: "building",
        illustration: "leadership",
        assist: "Leadership overview ready when you need it.",
        title: "See the whole school clearly",
        subtitle: "A calm overview for leaders who need multi-campus clarity.",
        metrics: [
          { label: "Campuses", value: "3", hint: "Active" },
          { label: "Collection", value: "86%", hint: "This term" },
          { label: "Attendance", value: "94%", hint: "This week" }
        ],
        panel_title: "Campus performance",
        activity_title: "Leadership signals",
        chart: [
          { label: "Ridge", value: 86 },
          { label: "Central", value: 78 },
          { label: "East", value: 91 }
        ],
        activity: [
          { title: "Ridge campus fees trending up", meta: "Finance · Today" },
          { title: "2 schools need staffing review", meta: "People · Yesterday" },
          { title: "Attendance strong across campuses", meta: "Insights · This week" }
        ]
      },
      {
        id: "admin",
        label: "Administrator",
        icon: "settings",
        illustration: "leadership",
        assist: "Keep daily operations moving smoothly.",
        title: "Keep daily operations moving",
        subtitle: "Records, staff and admissions without the chaos.",
        metrics: [
          { label: "Students", value: "842", hint: "Enrolled" },
          { label: "Staff", value: "61", hint: "Active" },
          { label: "Admissions", value: "18", hint: "In review" }
        ],
        panel_title: "Operational tasks",
        activity_title: "Upcoming events",
        points: [
          { icon: "users", text: "Verify 12 new student records" },
          { icon: "user-plus", text: "Review admissions shortlist" },
          { icon: "calendar", text: "Confirm PTA evening logistics" },
          { icon: "clipboard-check", text: "Publish weekly attendance summary" }
        ],
        activity: [
          { title: "Staff orientation — Friday 9:00", meta: "People · Upcoming" },
          { title: "12 new admission applications", meta: "Admissions · Today" },
          { title: "Sports day planning due", meta: "Events · This week" }
        ]
      },
      {
        id: "teacher",
        label: "Teacher",
        icon: "book-open",
        illustration: "hero-community",
        assist: "Your day, clearly laid out.",
        title: "Focus on teaching, not paperwork",
        subtitle: "Class tools that respect teaching time.",
        metrics: [
          { label: "Classes", value: "5", hint: "Today" },
          { label: "Present", value: "96%", hint: "JHS 2A" },
          { label: "Tasks", value: "4", hint: "Due soon" }
        ],
        panel_title: "Today’s lessons",
        activity_title: "Teaching tasks",
        schedule: [
          { time: "08:20", title: "Mathematics — JHS 2A", meta: "Room 12" },
          { time: "10:05", title: "Science practical", meta: "Lab B" },
          { time: "13:15", title: "English composition", meta: "Room 12" }
        ],
        activity: [
          { title: "Mark homework for JHS 2A", meta: "Assessments · Due" },
          { title: "Attendance follow-up — 2 learners", meta: "Class · Today" },
          { title: "Prepare quiz for Form 1", meta: "Planning · Tomorrow" }
        ]
      },
      {
        id: "bursar",
        label: "Bursar",
        icon: "wallet",
        illustration: "leadership",
        assist: "Collections clarity at a glance.",
        title: "Fees and cashflow you can trust",
        subtitle: "Collections and balances without late-night spreadsheets.",
        metrics: [
          { label: "Collected", value: "GHS 84k", hint: "This week" },
          { label: "Outstanding", value: "GHS 12k", hint: "Follow-up" },
          { label: "Reconciled", value: "97%", hint: "Payments" }
        ],
        panel_title: "Collection trend",
        activity_title: "Recent payments",
        chart: [
          { label: "Mon", value: 62 },
          { label: "Tue", value: 74 },
          { label: "Wed", value: 58 },
          { label: "Thu", value: 81 },
          { label: "Fri", value: 88 }
        ],
        activity: [
          { title: "Mobile money batch reconciled", meta: "Payments · Today" },
          { title: "12 families with balances due", meta: "Collections · Today" },
          { title: "Term invoice pack ready", meta: "Finance · This week" }
        ]
      },
      {
        id: "parent",
        label: "Parent",
        icon: "heart",
        illustration: "hero-community",
        assist: "Stay close to school life.",
        title: "Stay close to your child’s school life",
        subtitle: "Progress, announcements and fees — clearly presented.",
        metrics: [
          { label: "Progress", value: "On track", hint: "This term" },
          { label: "Attendance", value: "Present", hint: "Today" },
          { label: "Fees", value: "Settled", hint: "Current" }
        ],
        panel_title: "Upcoming activities",
        activity_title: "School announcements",
        schedule: [
          { time: "Thu", title: "Science project due", meta: "Classroom" },
          { time: "Sat", title: "Sports day", meta: "School field" },
          { time: "Mon", title: "Parent briefing", meta: "Hall" }
        ],
        activity: [
          { title: "New science project announced", meta: "Classroom · Today" },
          { title: "Term fee receipt available", meta: "Finance · This week" },
          { title: "Attendance noted present", meta: "School · Today" }
        ]
      }
    ]
  end

  def marketing_faqs
    [
      {
        q: "What is EduSentrix?",
        a: "EduSentrix is a school management workspace that helps school owners, administrators, teachers and finance teams run everyday operations with less friction — so more energy stays with learners."
      },
      {
        q: "Do we have to use every solution?",
        a: "No. Start with the solution your school needs most, then add more when you are ready."
      },
      {
        q: "Can we use EduSentrix for multiple schools?",
        a: "Yes. Multi-school leadership is part of the product direction for school owners managing more than one campus."
      },
      {
        q: "Do parents need an app?",
        a: "Parents will connect through Konect over time. Availability continues to expand as the product matures — we will share what is ready during early access."
      },
      {
        q: "Can we migrate existing school records?",
        a: "Migration support is planned carefully. During early access we will discuss your current records and the safest path forward for your school."
      },
      {
        q: "How is school information protected?",
        a: "Protecting school information is a core design priority. We do not claim certifications that have not been completed, and we will be clear about safeguards as the product matures."
      },
      {
        q: "How much does EduSentrix cost?",
        a: "Pricing will be shared during early-access conversations so we can match options to your school’s stage and needs."
      },
      {
        q: "Can we see a demonstration first?",
        a: "Yes. Request a demo and tell us which solution matters most — we will follow up from your enquiry."
      }
    ]
  end
end

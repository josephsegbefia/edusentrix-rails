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
      { id: "owner", label: "School Owner", icon: "landmark", illustration: "leadership", title: "A clearer picture. A confident next step.", subtitle: "See your school’s people, setup and next actions in one place.", highlights: [ "Institution overview", "Team & permissions", "Academic setup" ] },
      { id: "admin", label: "Administrator", icon: "contact-round", illustration: "leadership", title: "Keep the whole day moving.", subtitle: "A focused place for the records and handovers that keep a school organised.", highlights: [ "Student records", "Staff directory", "School structure" ], panel_title: "Your daily essentials", rows: [ [ "Student directory", "Find the right learner record", "users-round" ], [ "Staff & responsibilities", "Keep your team organised", "contact-round" ], [ "School structure", "Classes, levels and subjects", "notebook-tabs" ] ] },
      { id: "teacher", label: "Teacher", icon: "book-open", illustration: "hero-community", title: "More room for the work you love.", subtitle: "Bring class context, your teaching day and learner follow-up into focus.", highlights: [ "Your classes", "Teaching day", "Learner progress" ], panel_title: "A day in the classroom", rows: [ [ "Prepare the next lesson", "Your class. Your subject. A clear plan.", "book-open" ], [ "Know who needs support", "Turn learner context into a useful next step", "users-round" ], [ "Stay connected", "Keep the right conversations close", "message-circle" ] ] },
      { id: "bursar", label: "Bursar", icon: "wallet", illustration: "finance", title: "Bring clarity to every fee conversation.", subtitle: "Keep charges, payment records and follow-ups in an organised working view.", highlights: [ "Fee records", "Collection visibility", "Clear follow-up" ], panel_title: "A clearer collection routine", rows: [ [ "Understand the charges", "Start with an organised fee structure", "wallet" ], [ "Keep payment context", "A consistent record for the school office", "list-checks" ], [ "Follow up with confidence", "Know which conversations come next", "message-circle" ] ] },
      { id: "parent", label: "Parent", icon: "users-round", illustration: "connect", title: "Closer to the moments that matter.", subtitle: "A welcoming view of the updates, conversations and learning moments around school life.", highlights: [ "School updates", "Useful conversations", "Learning moments" ], panel_title: "Connected to school life", rows: [ [ "School announcements", "The updates your family needs", "bell" ], [ "Conversations with context", "Keep school questions in the right place", "message-circle" ], [ "Learning together", "Encouragement for the next discovery", "book-open" ] ] }
    ]
  end

  def marketing_faqs
    [
      { q: "What is EduSentrix?", a: "A connected school workspace for your institution, people, academic structure and everyday operations. It brings related work together so teams have a clearer place to start each day." },
      { q: "Do we have to use every solution?", a: "No. Begin with your school workspace and choose the solutions that match your priorities. A focused starting point helps your team build a useful daily routine." },
      { q: "Can we manage more than one school or campus?", a: "Yes. Organisations, schools and campuses have distinct identities, with memberships and permissions that keep each person in the right context." },
      { q: "How do families fit into the picture?", a: "Connect focuses on school communication, while Konect brings the community experience into a mobile setting. Explore both to find the right fit for your school’s family engagement." },
      { q: "Can we bring our existing school records?", a: "Start by reviewing your current records. Student and staff import workflows help you prepare a shared directory; our team can walk through the right starting point with you." },
      { q: "Who can see our school information?", a: "Access is tied to authenticated memberships and assigned roles. Owners and authorised administrators manage team access, and school records are scoped to the appropriate institution." },
      { q: "How do we find the right plan?", a: "Tell us about your school, team and priorities. We can discuss the right combination of products and solutions before you make a commitment." },
      { q: "Can we see it before deciding?", a: "Yes. Request a demo and tell us what you want to improve. We will use those priorities to guide a useful walkthrough." }
    ]
  end
end

# frozen_string_literal: true

module Marketing
  # Canonical public marketing registry for ED2-WEB-02 solution pages.
  # Enquiry interest values remain Title Case (MarketingEnquiry::SOLUTIONS).
  class SolutionCatalogue
    Entry = Struct.new(
      :slug, :name, :icon, :illustration, :accent, :accent_soft, :eyebrow,
      :headline, :support, :audience, :outcomes, :capabilities, :workflow,
      :standalone, :challenges, :faqs, :seo_title, :seo_description,
      :og_image, :preview_kind, keyword_init: true
    )

    ENTRIES = [
      Entry.new(
        slug: "finance",
        name: "Finance",
        icon: "wallet",
        illustration: "finance",
        accent: "#0f766e",
        accent_soft: "#ccfbf1",
        eyebrow: "EduSentrix Finance",
        headline: "Take control of your school’s finances.",
        support: "Know what has been paid, what is outstanding and where your school’s money is going.",
        audience: [ "School owners", "Bursars", "Accountants", "School administrators" ],
        outcomes: [
          "Organized school fee management",
          "Clear payment visibility",
          "Better understanding of outstanding balances",
          "Reduced reconciliation effort",
          "Easier financial oversight",
          "Clearer conversations about school fees"
        ],
        capabilities: [
          { title: "Fee structures", body: "Define fee plans that match how your school charges." },
          { title: "Invoicing & installments", body: "Issue invoices and support installment arrangements where needed." },
          { title: "Payment recording", body: "Capture payments and keep balances up to date." },
          { title: "Outstanding balances", body: "See who still owes and follow up with clarity." },
          { title: "Reconciliation cues", body: "Reduce spreadsheet chasing when matching payments." },
          { title: "Financial summaries", body: "Give leaders calm visibility without a full accounting suite." }
        ],
        workflow: [
          { step: "1", title: "Set fee structures", body: "Configure what each class or programme owes." },
          { step: "2", title: "Record payments", body: "Capture receipts and installment progress." },
          { step: "3", title: "Reconcile & report", body: "Review collections, outstanding balances and summaries." }
        ],
        standalone: "Start with Finance alone. Add Timetable, Attendance or Connect when your school is ready.",
        challenges: [
          { title: "Scattered fee records", body: "Payments live in notebooks, spreadsheets and chat threads." },
          { title: "Unclear outstanding balances", body: "Families and bursars struggle to agree what is still owed." },
          { title: "Late-night reconciliation", body: "Matching payments takes hours that leaders cannot spare." }
        ],
        faqs: [
          { q: "What does Finance help our school organise?", a: "Fee structures, payment records, outstanding balances and collection summaries. A clearer shared picture helps the bursar follow up and gives school leaders the context to make decisions." },
          { q: "Where should we start with our fee records?", a: "Bring your class fee structure, opening balances and current collection process to a walkthrough. We can map a sensible starting point around the way your school works." },
          { q: "How can it support conversations with families?", a: "A clear record of charges, payments and balances gives staff a consistent reference for answering questions and discussing payment arrangements." },
          { q: "Is Finance useful for school owners as well as bursars?", a: "Yes. Bursars need the detail behind collections; owners need an understandable overview. Role-based access keeps responsibilities clear." },
          { q: "How do we discuss payment channels and reconciliation?", a: "Tell us which payment channels your school uses when you request a demo. The walkthrough can focus on recording, matching and reviewing those payments." },
          { q: "Do we need to adopt every solution?", a: "Start with the area that matters most. Add academic, scheduling or communication tools around the same school identity as your needs grow." }
        ],
        seo_title: "School Fee Management Software — EduSentrix Finance",
        seo_description: "Organize school fees, outstanding balances and payment visibility with EduSentrix Finance.",
        og_image: "finance",
        preview_kind: "finance"
      ),
      Entry.new(
        slug: "timetable",
        name: "Timetable",
        icon: "calendar",
        illustration: "timetable",
        accent: "#6d28d9",
        accent_soft: "#ede9fe",
        eyebrow: "EduSentrix Timetable",
        headline: "Give every school day a better rhythm.",
        support: "Plan classes, coordinate teachers and create more organized school schedules.",
        audience: [ "Headteachers", "School administrators", "Academic coordinators", "Timetable officers" ],
        outcomes: [
          "Less manual scheduling effort",
          "Easier timetable adjustments",
          "Greater visibility into teacher workloads",
          "Fewer avoidable scheduling conflicts",
          "Clearer schedules for school communities"
        ],
        capabilities: [
          { title: "Class timetables", body: "Build weekly schedules that stay readable for staff and learners." },
          { title: "Teacher assignments", body: "Coordinate who teaches what, and when." },
          { title: "Lesson periods", body: "Configure periods that match your school day." },
          { title: "Availability & conflicts", body: "Surface clashes early so adjustments are calmer." },
          { title: "Versioning & publishing", body: "Draft, refine and share schedules intentionally." },
          { title: "Supported generation", body: "Use assisted generation where helpful — without promising every constraint can always be solved automatically." }
        ],
        workflow: [
          { step: "1", title: "Define the school day", body: "Set periods, classes and teaching assignments." },
          { step: "2", title: "Build the week", body: "Place lessons, review conflicts and refine." },
          { step: "3", title: "Publish with clarity", body: "Share a schedule your community can trust." }
        ],
        standalone: "Adopt Timetable on its own. Connect Attendance later if you want session-aware follow-up.",
        challenges: [
          { title: "Manual grid fatigue", body: "Building the week by hand invites avoidable clashes." },
          { title: "Opaque teacher load", body: "Leaders struggle to see who is overstretched." },
          { title: "Painful last-minute changes", body: "One substitution can unravel an entire day." }
        ],
        faqs: [
          { q: "Who is Timetable for?", a: "Administrators planning the school week, teachers managing their lessons and leaders who need a clear picture of how teaching time is organised." },
          { q: "What should we prepare before planning?", a: "Your school periods, class groups, subjects, teacher assignments and any scheduling constraints. Bringing these together makes planning more deliberate." },
          { q: "How does a shared timetable help teachers?", a: "A consistent reference for lessons, rooms and class groups reduces the need to chase separate versions of the schedule." },
          { q: "How should we handle a schedule change?", a: "Review the affected lessons and teacher commitments before sharing an updated schedule. Keep one agreed timetable as the reference for the school." },
          { q: "Can different school sections have different routines?", a: "Use the walkthrough to map the daily routines of your primary, secondary or other sections, including the places where their schedules overlap." },
          { q: "Where do we begin?", a: "Create your school workspace, organise your academic structure and request a Timetable walkthrough around your school week." }
        ],
        seo_title: "School Timetable Software — EduSentrix Timetable",
        seo_description: "Plan class schedules, teacher assignments and clearer school weeks with EduSentrix Timetable.",
        og_image: "timetable",
        preview_kind: "timetable"
      ),
      Entry.new(
        slug: "academics",
        name: "Academics",
        icon: "graduation-cap",
        illustration: "academics",
        accent: "#2563eb",
        accent_soft: "#dbeafe",
        eyebrow: "EduSentrix Academics",
        headline: "Help every learner move forward.",
        support: "Bring assessments, examinations, results and student progress together in one organized experience.",
        audience: [ "Academic coordinators", "Teachers", "Headteachers", "School administrators" ],
        outcomes: [
          "Easier assessment organization",
          "Consistent academic records",
          "Clearer student progress",
          "More efficient report preparation",
          "Better conversations with families"
        ],
        capabilities: [
          { title: "Assessment management", body: "Organize classroom assessments without scattered markbooks." },
          { title: "Grading policies", body: "Configure policies that reflect how your school grades." },
          { title: "Examinations & results", body: "Keep examination records and results orderly." },
          { title: "Report-card workflows", body: "Prepare reports with clearer review and release steps." },
          { title: "Progress views", body: "Help educators see who needs attention earlier." },
          { title: "Review before release", body: "Support leadership review before families see results." }
        ],
        workflow: [
          { step: "1", title: "Capture assessments", body: "Record marks against clear policies." },
          { step: "2", title: "Review results", body: "Leaders and teachers confirm readiness." },
          { step: "3", title: "Share progress", body: "Release report cards and progress conversations calmly." }
        ],
        standalone: "Begin with Academics. Connect parent progress updates later when your community is ready.",
        challenges: [
          { title: "Fragmented markbooks", body: "Results live in too many places to trust." },
          { title: "Slow report seasons", body: "Preparing report cards becomes an annual scramble." },
          { title: "Uneven family conversations", body: "Parents need clearer progress stories, earlier." }
        ],
        faqs: [
          { q: "What does Academics bring together?", a: "The relationship between classes, subjects, assessments and student progress, so academic work has a consistent structure across the school." },
          { q: "Who benefits from a shared academic structure?", a: "Teachers get a clear context for class work, academic leaders get better visibility and families can have more informed conversations about learning." },
          { q: "How should we prepare our grading policies?", a: "Bring your assessment categories, grading approach and report-review process to a walkthrough. These school decisions should guide your setup." },
          { q: "Can our school choose its own education levels?", a: "The school workspace lets you configure education levels and class groups. Country and timezone settings remain separate from curriculum choices." },
          { q: "How do we improve the quality of academic records?", a: "Start with consistent class and subject names, clear ownership and a review process. Shared records make inconsistencies easier to identify." },
          { q: "Can we start by organising classes and subjects?", a: "Yes. Create your workspace and establish your academic year, education levels, classes and subjects before expanding your academic workflow." }
        ],
        seo_title: "School Assessment & Report Card Software — EduSentrix Academics",
        seo_description: "Organize assessments, results and student progress with EduSentrix Academics.",
        og_image: "academics",
        preview_kind: "academics"
      ),
      Entry.new(
        slug: "connect",
        name: "Connect",
        icon: "users",
        illustration: "connect",
        accent: "#0e7490",
        accent_soft: "#cffafe",
        eyebrow: "EduSentrix Connect",
        headline: "A school community that stays connected.",
        support: "Create a clearer line of communication between your school, its educators and its families.",
        audience: [ "School administrators", "School leaders", "Teachers", "Parents" ],
        outcomes: [
          "Fewer scattered communications",
          "Better organized school announcements",
          "Easier family engagement",
          "Clearer communication responsibilities",
          "More connected school communities"
        ],
        capabilities: [
          { title: "School announcements", body: "Publish updates families can actually find." },
          { title: "School-to-parent messaging", body: "Keep important conversations in one organized place." },
          { title: "Organized inboxes", body: "Route enquiries so the right people respond." },
          { title: "Email conversations", body: "Support threaded email where schools need it." },
          { title: "Communication history", body: "Retain context for follow-ups without chat archaeology." },
          { title: "Future Konect integration", body: "Grow toward a closer mobile experience for families over time." }
        ],
        workflow: [
          { step: "1", title: "Announce with clarity", body: "Share school updates through one organized channel." },
          { step: "2", title: "Respond with ownership", body: "Route conversations to the right staff." },
          { step: "3", title: "Keep history handy", body: "Return to context whenever families follow up." }
        ],
        standalone: "Use Connect to calm school communications first. Pair it with Academics or Finance later for richer updates.",
        challenges: [
          { title: "Messages everywhere", body: "WhatsApp groups, emails and hallway notes compete for attention." },
          { title: "Unclear ownership", body: "Families do not know who will reply." },
          { title: "Lost context", body: "Important conversations disappear into personal phones." }
        ],
        faqs: [
          { q: "What is Connect for?", a: "School announcements and family conversations that need a clear audience, a consistent home and the right context." },
          { q: "How is Connect different from Konect?", a: "Connect is the school communication solution within EduSentrix. Konect is the wider mobile community experience for staying close to school life." },
          { q: "Why move beyond scattered chat groups?", a: "School information is easier to follow when families know where to find updates and staff have clear responsibility for each conversation." },
          { q: "What makes a useful school announcement?", a: "A clear audience, a concise message and an obvious next step. Build your communication process around what families need to know and do." },
          { q: "How should we organise communication responsibilities?", a: "Decide who can publish whole-school updates, who handles class conversations and how families can raise questions. School roles help keep those responsibilities clear." },
          { q: "Can we discuss our current communication tools?", a: "Yes. Request a walkthrough and tell us how your office, teachers and families communicate today so the conversation focuses on your real needs." }
        ],
        seo_title: "School-Parent Communication Software — EduSentrix Connect",
        seo_description: "Organize school announcements and family conversations with EduSentrix Connect.",
        og_image: "connect",
        preview_kind: "connect"
      ),
      Entry.new(
        slug: "admissions",
        name: "Admissions",
        icon: "user-plus",
        illustration: "admissions",
        accent: "#b45309",
        accent_soft: "#fef3c7",
        eyebrow: "EduSentrix Admissions",
        headline: "Make every new beginning simpler.",
        support: "Give prospective families a welcoming experience while keeping school admissions organized.",
        audience: [ "Admissions officers", "Administrators", "School owners", "Headteachers" ],
        outcomes: [
          "Organized applications",
          "Better visibility into admissions progress",
          "Less repetitive information entry",
          "Easier coordination between school staff",
          "A more welcoming experience for families"
        ],
        capabilities: [
          { title: "Application records", body: "Keep prospective learner information in one place." },
          { title: "Admissions review", body: "Help staff evaluate applications with shared context." },
          { title: "Status tracking", body: "See where each applicant is in the journey." },
          { title: "Document workflows", body: "Keep supporting documents connected to the application and review stage." },
          { title: "Enrollment transition", body: "Move admitted learners into school records more calmly." },
          { title: "Guided onboarding", body: "Help families start school life with clearer next steps." }
        ],
        workflow: [
          { step: "1", title: "Capture interest", body: "Record applications and supporting details." },
          { step: "2", title: "Review together", body: "Staff evaluate and update statuses with shared visibility." },
          { step: "3", title: "Welcome & enroll", body: "Transition admitted learners into the school community." }
        ],
        standalone: "Adopt Admissions independently. Connect Finance later if application fees become part of your process.",
        challenges: [
          { title: "Paper-heavy intake", body: "Applications stall in folders and inboxes." },
          { title: "Invisible pipeline", body: "Leaders cannot see who is waiting, offered or enrolled." },
          { title: "Repetitive follow-ups", body: "Families are asked for the same information twice." }
        ],
        faqs: [
          { q: "What does Admissions help a school see?", a: "Where each application stands, what information is still needed and which decisions or follow-ups come next." },
          { q: "Who should be involved in an admissions workflow?", a: "The staff who receive applications, review documents, make decisions and welcome new families. A shared process keeps handovers clear." },
          { q: "How should we organise application documents?", a: "Agree which documents are needed at each stage and who reviews them. Clear requirements reduce repeated requests to families." },
          { q: "How do admissions and student records relate?", a: "An accepted application is the beginning of a student’s school record. Planning that handover helps avoid collecting the same information twice." },
          { q: "Can our school keep its own admissions process?", a: "Your review stages, entry requirements and decision responsibilities should guide the workflow. Bring them to your walkthrough." },
          { q: "What is the best first step?", a: "Map one admissions cycle: enquiry, application, review, decision and enrolment. We can use that journey to discuss the right setup for your school." }
        ],
        seo_title: "School Admissions Software — EduSentrix Admissions",
        seo_description: "Organize school applications, review stages and enrollment journeys with EduSentrix Admissions.",
        og_image: "admissions",
        preview_kind: "admissions"
      ),
      Entry.new(
        slug: "attendance",
        name: "Attendance",
        icon: "clipboard-check",
        illustration: "attendance",
        accent: "#be123c",
        accent_soft: "#ffe4e6",
        eyebrow: "EduSentrix Attendance",
        headline: "Every student. Every school day.",
        support: "Make attendance easier to record, understand and follow up on.",
        audience: [ "Teachers", "School administrators", "Headteachers", "School owners" ],
        outcomes: [
          "Less repetitive attendance administration",
          "Clearer daily attendance visibility",
          "Easier identification of attendance concerns",
          "Organized historical records",
          "Better-informed student support"
        ],
        capabilities: [
          { title: "Daily class attendance", body: "Record presence quickly during the school day." },
          { title: "Attendance summaries", body: "See patterns across classes and days." },
          { title: "Attendance history", body: "Keep organized records for follow-up and support." },
          { title: "Configurable statuses", body: "Reflect how your school marks present, absent and late." },
          { title: "Leadership visibility", body: "Help leaders spot concerns earlier." },
          { title: "Relevant family updates", body: "Keep attendance follow-up connected to the conversations your school has with families." }
        ],
        workflow: [
          { step: "1", title: "Record the day", body: "Teachers mark class attendance quickly." },
          { step: "2", title: "Review patterns", body: "Leaders see who may need attention." },
          { step: "3", title: "Follow up calmly", body: "Support learners with clearer context." }
        ],
        standalone: "Use Attendance without Timetable if your school prefers roster-based sessions. Add Connect later for family updates.",
        challenges: [
          { title: "Paper registers", body: "Daily marking is slow and hard to summarize." },
          { title: "Hidden patterns", body: "Repeated absences are noticed too late." },
          { title: "Fragmented follow-up", body: "Teachers, offices and families lack a shared picture." }
        ],
        faqs: [
          { q: "Why bring attendance into a shared workspace?", a: "A shared record helps teachers, the school office and leaders understand the day without collecting and combining separate registers." },
          { q: "What should teachers be able to record?", a: "A clear mark against the correct class roster, with enough context for the school to understand absences, lateness and follow-up needs." },
          { q: "How can leaders make attendance records useful?", a: "Look for repeated absences and changes over time, then combine those signals with knowledge of the learner’s circumstances." },
          { q: "How should our school define attendance statuses?", a: "Agree what present, absent and late mean in your school and who can correct a mark. Consistency makes summaries more meaningful." },
          { q: "What does a helpful family follow-up look like?", a: "Use a clear record and a respectful conversation to understand the reason for an absence and agree the support a learner needs." },
          { q: "Do we have to change all our school processes at once?", a: "No. Begin with a clear class roster and a daily routine, then extend the workflow as your staff become comfortable." }
        ],
        seo_title: "School Attendance Software — EduSentrix Attendance",
        seo_description: "Record daily attendance, spot concerns earlier and keep clearer school records with EduSentrix Attendance.",
        og_image: "attendance",
        preview_kind: "attendance"
      )
    ].freeze

    class << self
      def all
        ENTRIES
      end

      def slugs
        ENTRIES.map(&:slug)
      end

      def find(slug)
        ENTRIES.find { |entry| entry.slug == slug.to_s }
      end

      def find!(slug)
        find(slug) || raise(ActiveRecord::RecordNotFound, "Unknown solution #{slug}")
      end

      def enquiry_name_for(slug_or_name)
        value = slug_or_name.to_s.strip
        return if value.blank?

        entry = find(value.downcase) || ENTRIES.find { |e| e.name.casecmp?(value) }
        entry&.name
      end

      def homepage_cards
        ENTRIES.map do |entry|
          {
            key: entry.slug,
            name: entry.name,
            icon: entry.icon,
            illustration: entry.illustration,
            accent: entry.accent,
            blurb: entry.support,
            headline: entry.headline.split(".").first,
            preview: entry.outcomes.first,
            highlights: entry.outcomes.first(3)
          }
        end
      end
    end
  end
end

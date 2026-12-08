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
        audience: ["School owners", "Bursars", "Accountants", "School administrators"],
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
          { q: "Can we use Finance independently?", a: "Yes. Finance is designed to stand alone. You can add other solutions later." },
          { q: "Can different classes have different school fees?", a: "Yes. Fee structures are intended to reflect how your school charges different classes or programmes." },
          { q: "Can families pay in installments?", a: "Installment arrangements are part of the intended Finance experience and will be refined during early access." },
          { q: "How will payments be reconciled?", a: "Finance is designed to help schools record payments and reduce reconciliation friction. Provider integrations expand as readiness allows — we do not advertise unsupported banking features." },
          { q: "Can we bring existing fee records?", a: "Migration support is planned carefully. During early access we will discuss your current records and a safe path forward." },
          { q: "Which payment methods will be supported?", a: "Payment-method availability will be shared during early-access conversations. We do not invent provider availability on the public site." }
        ],
        seo_title: "School Fee Management Software — EduSentrix Finance",
        seo_description: "Organize school fees, outstanding balances and payment visibility with EduSentrix Finance — early access for African schools.",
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
        audience: ["Headteachers", "School administrators", "Academic coordinators", "Timetable officers"],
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
          { q: "Can we use Timetable without other modules?", a: "Yes. Timetable is designed for standalone adoption." },
          { q: "Can schools define their own lesson periods?", a: "Yes. Configurable lesson periods are part of the intended Timetable experience." },
          { q: "How will teacher conflicts be handled?", a: "Conflict detection is intended to highlight clashes early. Not every scheduling puzzle can be solved automatically — schools remain in control of adjustments." },
          { q: "Can we adjust a generated timetable?", a: "Yes. Manual refinement after assisted generation is an expected part of the workflow." },
          { q: "Can we manage different school levels?", a: "Timetable is designed to support schools with multiple levels and class structures. Exact configurations will be refined with early-access schools." },
          { q: "How will teachers access their schedules?", a: "Teachers will access schedules through the EduSentrix workspace as the product matures. Publishing clarity is a core design priority." }
        ],
        seo_title: "School Timetable Software — EduSentrix Timetable",
        seo_description: "Plan class schedules, teacher assignments and clearer school weeks with EduSentrix Timetable — early access for schools.",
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
        audience: ["Academic coordinators", "Teachers", "Headteachers", "School administrators"],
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
          { q: "Can grading policies differ between schools?", a: "Yes. Configurable grading policies are part of the intended Academics direction." },
          { q: "How will report cards work?", a: "Report-card workflows are planned with review and release steps so schools stay in control of what families see." },
          { q: "Can teachers manage their own assessments?", a: "Teachers are intended to manage classroom assessments within school policies." },
          { q: "Can school leaders review results before release?", a: "Yes. Review-before-release is a core design priority for Academics." },
          { q: "How will parents access academic information?", a: "Family-facing progress will expand through EduSentrix and Konect over time. Availability grows with the product." },
          { q: "Will different curricula be supported?", a: "Curriculum and grading support will expand carefully. We do not advertise unvalidated curricula as currently supported." }
        ],
        seo_title: "School Assessment & Report Card Software — EduSentrix Academics",
        seo_description: "Organize assessments, results and student progress with EduSentrix Academics — early access for schools.",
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
        audience: ["School administrators", "School leaders", "Teachers", "Parents"],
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
          { q: "How will schools communicate with parents?", a: "Connect is designed for announcements and organized school-to-family messaging. Channels expand as readiness allows." },
          { q: "Can teachers communicate with families?", a: "Yes. Teacher-to-family communication is part of the intended Connect experience, within school policies." },
          { q: "Will parents need to download Konect?", a: "Konect will deepen the family experience over time. Parent app availability continues to expand — we do not claim it is fully released today." },
          { q: "How will school announcements work?", a: "Schools will publish announcements from an organized workspace so updates are easier to find and trust." },
          { q: "Can schools organize incoming enquiries?", a: "Organized school inboxes and conversation ownership are core Connect design priorities." },
          { q: "Can Connect be used independently?", a: "Yes. Connect can start on its own and grow alongside other solutions." }
        ],
        seo_title: "School-Parent Communication Software — EduSentrix Connect",
        seo_description: "Organize school announcements and family conversations with EduSentrix Connect — early access for schools.",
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
        audience: ["Admissions officers", "Administrators", "School owners", "Headteachers"],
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
          { title: "Document workflows", body: "Organize supporting documents as infrastructure matures." },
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
          { q: "How will schools organize applications?", a: "Admissions is designed around application records, review stages and status tracking." },
          { q: "Can staff review prospective students?", a: "Yes. Shared review context for admissions staff is a core outcome." },
          { q: "How will application documents be managed?", a: "Document workflows are part of the intended direction and mature with product infrastructure. We do not claim a completed portal today." },
          { q: "Can admitted students transition into school records?", a: "Yes. Enrollment transition into school records is an intended Admissions outcome." },
          { q: "Can schools use their own admissions processes?", a: "EduSentrix is designed to support school-specific admissions journeys rather than force a single rigid process." },
          { q: "Can Admissions be adopted independently?", a: "Yes. Start with Admissions and add other solutions when ready." }
        ],
        seo_title: "School Admissions Software — EduSentrix Admissions",
        seo_description: "Organize school applications, review stages and enrollment journeys with EduSentrix Admissions — early access.",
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
        audience: ["Teachers", "School administrators", "Headteachers", "School owners"],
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
          { title: "Relevant family updates", body: "Share attendance signals through Connect as readiness allows." }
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
          { q: "How will teachers record attendance?", a: "Teachers are intended to mark daily class attendance through a calm classroom experience." },
          { q: "Can attendance be reviewed by school leaders?", a: "Yes. Leadership visibility into attendance patterns is a core outcome." },
          { q: "Will schools be able to view historical records?", a: "Organized attendance history is part of the intended Attendance experience." },
          { q: "Can attendance statuses be customized?", a: "Configurable statuses are planned so schools can reflect present, absent, late and related marks." },
          { q: "How will parents receive relevant updates?", a: "Family updates are intended to expand through Connect over time. Availability grows with the product." },
          { q: "Can Attendance be used independently?", a: "Yes. Attendance can work from class rosters without requiring Timetable." }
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

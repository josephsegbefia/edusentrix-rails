# frozen_string_literal: true

module Marketing
  # Canonical public marketing registry for ED2-WEB-03 product pages.
  class ProductCatalogue
    Entry = Struct.new(
      :slug, :name, :tagline, :icon, :illustration, :accent, :accent_soft,
      :eyebrow, :headline, :support, :positioning, :benefits, :faqs,
      :seo_title, :seo_description, :enquiry_name, keyword_init: true
    )

    ENTRIES = [
      Entry.new(
        slug: "edusentrix",
        name: "EduSentrix",
        tagline: "Manage beautifully.",
        icon: "building",
        illustration: "getting-started",
        accent: "#6d28d9",
        accent_soft: "#ede9fe",
        eyebrow: "School management platform",
        headline: "Everything your school needs. Beautifully connected.",
        support: "Bring your people, finances, schedules and everyday school operations together. Start with what you need and build the school workspace that works for you.",
        positioning: "EduSentrix is the school-management platform within a wider education ecosystem that also includes Konect and EduSentrix Learn.",
        benefits: [
          { title: "Independently adoptable solutions", body: "Start with Finance, Timetable or another solution — then grow." },
          { title: "Connected school operations", body: "Give teams a calmer shared picture of everyday school work." },
          { title: "Role-specific experiences", body: "Owners, administrators, bursars and teachers each get useful views." },
          { title: "Flexible institutional structures", body: "Support schools of different sizes and multi-campus groups as the product matures." },
          { title: "Clearer financial and operational visibility", body: "Reduce spreadsheet chasing without promising a full accounting suite." },
          { title: "Less administrative complexity", body: "Help schools spend more energy on learners and less on fragmented tools." }
        ],
        faqs: [
          { q: "Is EduSentrix one product or many solutions?", a: "EduSentrix is the school-management platform. Inside it, solutions such as Finance and Timetable can be adopted independently." },
          { q: "Do we need every solution to begin?", a: "No. Start with the solution that solves today’s challenge and add more when ready." },
          { q: "How does EduSentrix relate to Konect?", a: "EduSentrix is the school workspace. Konect is the mobile community experience that helps schools stay closer to families over time." },
          { q: "How does EduSentrix relate to Learn?", a: "EduSentrix Learn is a distinct learning experience. Schools may use EduSentrix without Learn, and independent learners may eventually participate even when their school does not use EduSentrix." },
          { q: "Is EduSentrix available today?", a: "EduSentrix is opening through early access. Product previews on this site are marketing concepts, not a released school workspace." },
          { q: "Can multi-school groups use EduSentrix?", a: "Multi-school leadership is part of the product direction. Exact configurations will be refined with early-access institutions." }
        ],
        seo_title: "EduSentrix — School Management Software",
        seo_description: "Connect school operations with independently adoptable EduSentrix solutions — early access for African schools.",
        enquiry_name: "EduSentrix"
      ),
      Entry.new(
        slug: "konect",
        name: "Konect",
        tagline: "Stay closer.",
        icon: "users",
        illustration: "konect",
        accent: "#0e7490",
        accent_soft: "#cffafe",
        eyebrow: "Mobile school community",
        headline: "School feels closer with Konect.",
        support: "Stay connected to the people, moments and information that matter throughout every school day.",
        positioning: "Konect is a distinct mobile product intended to connect schools, teachers, administrators and families — not merely another EduSentrix solution module.",
        benefits: [
          { title: "Fewer scattered conversations", body: "Bring school updates out of fragmented chats and hallway notes." },
          { title: "Clearer family engagement", body: "Help parents stay informed about what matters." },
          { title: "Mobile-first community", body: "Designed for the phones school communities already use." },
          { title: "Complementary to EduSentrix", body: "Grow alongside the school workspace without forcing every module at once." }
        ],
        faqs: [
          { q: "Is Konect part of EduSentrix?", a: "Konect is a distinct product in the EduSentrix education ecosystem, focused on mobile community connection." },
          { q: "Will parents need Konect?", a: "Konect is intended to deepen the family experience over time. Availability expands as the product matures — we do not claim store availability today." },
          { q: "Are these screens from the real Konect app?", a: "No. The previews on this page are HTML marketing concepts. The Konect application is developed separately and has not been verified as identical screenshots here." },
          { q: "Can schools use Konect without EduSentrix?", a: "Product relationships will mature carefully. Early access conversations will clarify what is available for your school." },
          { q: "Does Konect send live messages from this website?", a: "No. This marketing site does not send notifications or messages." },
          { q: "Is Konect on the App Store or Google Play?", a: "We do not advertise store availability without evidence. Ask during early access if you want the latest readiness update." }
        ],
        seo_title: "Konect — School Community Mobile Experience",
        seo_description: "Stay closer to school communities with Konect — a mobile experience for schools, teachers and families. Early access.",
        enquiry_name: "Konect"
      ),
      Entry.new(
        slug: "learn",
        name: "EduSentrix Learn",
        tagline: "Learn with curiosity.",
        icon: "sparkles",
        illustration: "learn",
        accent: "#b45309",
        accent_soft: "#fef3c7",
        eyebrow: "Learning experience",
        headline: "Big dreams begin with little discoveries.",
        support: "Explore new ideas, challenge yourself, build confidence and discover the joy of learning at your own pace.",
        positioning: "EduSentrix Learn is a distinct learning experience. Independent learners may eventually participate even when their schools do not use EduSentrix.",
        benefits: [
          { title: "Curiosity-led exploration", body: "Encourage learners to discover ideas with confidence." },
          { title: "Daily Quest", body: "Short, engaging activities that keep learning moving." },
          { title: "Leo AI Tutor", body: "A supportive tutoring concept using clearly identified demonstration content — not a live AI session on this site." },
          { title: "Progress you can see", body: "Help learners, parents and schools follow growth over time." },
          { title: "Curriculum-aligned direction", body: "Learning support expands carefully; we do not advertise unvalidated curricula as currently supported." },
          { title: "Independent learning path", body: "Designed so learning is not locked only to school administration tools." }
        ],
        faqs: [
          { q: "Who is EduSentrix Learn for?", a: "Learners, parents and guardians, teachers and schools. Public enquiries should come from adults or institutional contacts." },
          { q: "Do schools need EduSentrix to use Learn?", a: "Architecture supports independent learners over time. Exact availability will be clarified during early access." },
          { q: "Is Leo a live AI tutor on this website?", a: "No. Leo demonstrations here use prerecorded fictional educational content. This site does not call an AI API." },
          { q: "Will Learn guarantee better exam results?", a: "No. We do not guarantee examination outcomes." },
          { q: "Do you collect children’s information here?", a: "No. Marketing enquiries use adult or institutional contact details only." },
          { q: "Is Learn fully released?", a: "Learn is presented as an early-access product vision. The separate Learn application still requires further inspection before Rails API integration is finalized." }
        ],
        seo_title: "EduSentrix Learn — Curious Learning for Students",
        seo_description: "Explore Daily Quest, progress and Leo Tutor concepts with EduSentrix Learn — a curiosity-led learning experience. Early access.",
        enquiry_name: "EduSentrix Learn"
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
        find(slug) || raise(ActiveRecord::RecordNotFound, "Unknown product #{slug}")
      end

      def enquiry_name_for(slug_or_name)
        value = slug_or_name.to_s.strip
        return if value.blank?

        entry = find(value.downcase) || ENTRIES.find { |e| e.name.casecmp?(value) || e.enquiry_name.casecmp?(value) }
        entry&.enquiry_name
      end
    end
  end
end

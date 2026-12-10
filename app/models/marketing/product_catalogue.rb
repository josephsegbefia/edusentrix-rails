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
          { title: "Flexible institutional structures", body: "Keep organisations, schools and campuses connected, with access scoped to each team." },
          { title: "Clearer financial and operational visibility", body: "Bring the right records and responsibilities into a shared school workspace." },
          { title: "Less administrative complexity", body: "Help schools spend more energy on learners and less on fragmented tools." }
        ],
        faqs: [
          { q: "What is EduSentrix?", a: "A school workspace for organising your institution, people, academic structure and everyday operations, with solutions that bring related work together." },
          { q: "Can we start small?", a: "Yes. Create your school workspace, complete your school profile and add the people and academic structure you need. Choose additional solutions around your priorities." },
          { q: "Can one organisation manage several schools?", a: "EduSentrix supports organisations, schools and campuses with scoped memberships. Each person works within the institutional context and permissions assigned to them." },
          { q: "How do staff get access?", a: "An authorised owner or administrator invites team members and assigns the appropriate roles. The workspace keeps access tied to those memberships." },
          { q: "How do we bring existing records across?", a: "Begin with a review of your current records. Student and staff directories provide import workflows; a walkthrough can help you prepare a clean starting point." },
          { q: "How do we get started?", a: "Register your school, verify your account and follow the guided setup. If you want help choosing a starting point, request a demo with our team." }
        ],
        seo_title: "EduSentrix — School Management Software",
        seo_description: "Connect your people, academic structure and school operations in one thoughtful EduSentrix workspace.",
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
        positioning: "Konect brings the school community into a mobile experience, connecting the people behind every school day.",
        benefits: [
          { title: "Fewer scattered conversations", body: "Bring school updates out of fragmented chats and hallway notes." },
          { title: "Clearer family engagement", body: "Help parents stay informed about what matters." },
          { title: "Mobile-first community", body: "Designed for the phones school communities already use." },
          { title: "Complementary to EduSentrix", body: "Grow alongside the school workspace without forcing every module at once." }
        ],
        faqs: [
          { q: "What is Konect?", a: "The mobile community experience in the EduSentrix family, bringing school updates and useful conversations closer to families and staff." },
          { q: "How does it relate to Connect?", a: "Connect focuses on school communication inside EduSentrix. Konect brings the community experience into a mobile setting." },
          { q: "Who is it designed around?", a: "Parents and guardians following school life, teachers sharing context and administrators helping a school community stay informed." },
          { q: "What should families be able to find?", a: "Relevant announcements, school events and a clear route to the conversations that matter to their child’s school life." },
          { q: "How can our school explore Konect?", a: "Request a walkthrough and tell us how families and staff communicate today. We can focus the conversation on your community’s needs." },
          { q: "Do we need every EduSentrix solution?", a: "A school’s communication needs are a useful starting point of their own. Discuss the right combination of products for your community with our team." }
        ],
        seo_title: "Konect — School Community Mobile Experience",
        seo_description: "Stay closer to school communities with Konect — a mobile experience for schools, teachers and families.",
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
        positioning: "EduSentrix Learn puts curiosity at the centre, with focused practice and encouragement for each learner’s next discovery.",
        benefits: [
          { title: "Curiosity-led exploration", body: "Encourage learners to discover ideas with confidence." },
          { title: "Daily Quest", body: "Short, engaging activities that keep learning moving." },
          { title: "Leo AI Tutor", body: "Guided explanations and practice that make the next step easier to understand." },
          { title: "Progress you can see", body: "Help learners, parents and schools follow growth over time." },
          { title: "Curriculum-aligned direction", body: "Connect everyday practice with the topics a learner is exploring in class." },
          { title: "Independent learning path", body: "Give learning its own space, alongside the tools that organise school life." }
        ],
        faqs: [
          { q: "Who is EduSentrix Learn for?", a: "Learners building confidence, families encouraging curiosity and educators looking for engaging ways to support practice." },
          { q: "What is Daily Quest?", a: "A short, focused learning activity that gives a learner a manageable challenge and a reason to return to practice." },
          { q: "What does Leo Tutor focus on?", a: "Guided explanations, questions and opportunities to practise. The goal is to help learners understand a topic and take the next step with confidence." },
          { q: "How does Learn complement the classroom?", a: "Use practice and discovery alongside classroom goals. Teachers and families provide the context and encouragement that make learning meaningful." },
          { q: "How is Learn different from EduSentrix?", a: "EduSentrix organises school operations. Learn focuses on the learner’s experience: exploring subjects, practising skills and recognising progress." },
          { q: "How can a family or school find out more?", a: "Request a walkthrough using an adult parent, guardian or institutional contact. Tell us who you are supporting and what you want to explore." }
        ],
        seo_title: "EduSentrix Learn — Curious Learning for Students",
        seo_description: "Explore Daily Quest, learning progress and Leo Tutor with EduSentrix Learn — a curiosity-led learning experience.",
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

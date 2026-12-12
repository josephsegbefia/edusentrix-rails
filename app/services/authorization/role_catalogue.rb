# frozen_string_literal: true

module Authorization
  module RoleCatalogue
    Role = Data.define(:key, :name, :description, :allowed_scopes, :permissions)

    ROLES = [
      Role.new(
        "organisation_owner", "Organisation owner", "Multi-school oversight",
        %w[organisation],
        %w[
          school.settings.manage schools.create campuses.manage academics.structure.manage
          people.students.manage people.staff.manage people.guardians.manage
          people.memberships.read people.memberships.manage people.roles.assign
          invitations.sms.manage imports.run exports.run audit.read files.read files.upload tasks.read notifications.read
          communications.history.read communications.preferences.manage
          scheduling.week.manage scheduling.week.read scheduling.week.confirm
          finance.reports.read billing.subscription.read billing.subscription.manage billing.invoices.read billing.entitlements.manage
          timetable.configure timetable.draft.manage timetable.generate timetable.publish timetable.export timetable.read
          timetable.availability.manage timetable.workload.manage timetable.facilities.manage timetable.rules.manage
          attendance.read admissions.review connect.inbox.manage
        ]
      ),
      Role.new(
        "school_owner", "School owner", "School oversight and approvals",
        %w[school],
        %w[
          school.settings.manage campuses.manage academics.structure.manage
          people.students.manage people.staff.manage people.guardians.manage
          people.memberships.read people.memberships.manage people.roles.assign
          invitations.sms.manage imports.run exports.run audit.read files.read files.upload tasks.read notifications.read
          communications.history.read communications.preferences.manage
          scheduling.week.manage scheduling.week.read scheduling.week.confirm
          finance.invoices.manage finance.reports.read academics.reports.release
          timetable.configure timetable.draft.manage timetable.generate timetable.publish timetable.export timetable.read
          timetable.availability.manage timetable.workload.manage timetable.facilities.manage timetable.rules.manage
          attendance.read admissions.offer connect.inbox.manage billing.subscription.read billing.subscription.manage billing.invoices.read billing.entitlements.manage
        ]
      ),
      Role.new(
        "school_administrator", "School administrator", "Day-to-day school operations",
        %w[school campus],
        %w[
          school.settings.manage campuses.manage academics.structure.manage
          people.students.manage people.staff.manage people.guardians.manage
          people.memberships.read people.memberships.manage
          invitations.sms.manage imports.run exports.run audit.read files.read files.upload tasks.read notifications.read
          communications.history.read communications.preferences.manage
          scheduling.week.manage scheduling.week.read scheduling.week.confirm
          finance.invoices.manage finance.payments.collect finance.reports.read academics.reports.release
          timetable.configure timetable.draft.manage timetable.generate timetable.publish timetable.export timetable.read
          timetable.availability.manage timetable.workload.manage timetable.facilities.manage timetable.rules.manage
          attendance.mark attendance.read
          admissions.review admissions.offer connect.inbox.manage connect.send billing.subscription.read billing.invoices.read
        ]
      ),

      Role.new(
        "bursar", "Bursar / accountant", "Financial operations",
        %w[school campus],
        %w[finance.invoices.manage finance.payments.collect finance.reports.read billing.subscription.read billing.subscription.manage billing.invoices.read people.students.manage notifications.read]
      ),
      Role.new(
        "teacher", "Teacher", "Teaching and class-scoped academic work",
        %w[school campus],
        %w[
          teaching.assignments.read teaching.roster.read teaching.profile.manage
          notifications.read tasks.read
          academics.marks.enter timetable.read attendance.mark attendance.read connect.send
        ]
      ),
      Role.new(
        "admissions_officer", "Admissions officer", "Admissions workflow",
        %w[school],
        %w[admissions.review admissions.offer people.students.manage people.guardians.manage notifications.read]
      ),
      Role.new(
        "librarian", "Librarian", "Library operations",
        %w[school campus],
        %w[timetable.read notifications.read]
      ),
      Role.new(
        "general_staff", "General staff", "Limited operational duties",
        %w[school campus],
        %w[timetable.read attendance.read connect.send notifications.read]
      ),
      Role.new(
        "parent_guardian", "Parent/Guardian", "Linked ward access for families",
        %w[school campus],
        %w[family.children.read notifications.read timetable.read attendance.read finance.reports.read]
      ),
      Role.new(
        "student", "Student", "Self-scoped academic access",
        %w[school campus],
        %w[timetable.read attendance.read]
      ),
      Role.new(
        "independent_learner", "Independent learner", "Learn without school customer (deferred registration)",
        %w[organisation],
        %w[]
      )
    ].freeze

    INDEX = ROLES.index_by(&:key).freeze

    PLATFORM_PERMISSIONS = %w[
      platform.support.access
      platform.institutions.manage
      platform.commercial.read
      platform.commercial.manage
      platform.commercial.publish
    ].freeze

    module_function

    def all
      ROLES
    end

    def keys
      INDEX.keys
    end

    def fetch(key)
      INDEX.fetch(key)
    end

    def label_for(key)
      INDEX[key.to_s]&.name || key.to_s.tr("_", " ").split.map(&:capitalize).join(" ")
    end

    def description_for(key)
      INDEX[key.to_s]&.description
    end

    def allowed_for_scope?(role_key, scope_type)
      role = INDEX[role_key]
      return false unless role

      role.allowed_scopes.include?(scope_type)
    end

    def permissions_for(role_keys)
      role_keys.flat_map { |key| INDEX.fetch(key).permissions }.uniq
    end
  end
end

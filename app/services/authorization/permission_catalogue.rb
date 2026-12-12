# frozen_string_literal: true

module Authorization
  # Canonical permission identifiers from ED2_PERSONAS_AND_PERMISSIONS_SPEC §8 (foundation subset).
  module PermissionCatalogue
    Permission = Data.define(:key, :name, :description, :domain, :applicable_scopes)

    CATALOGUE = [
      Permission.new("school.settings.manage", "Manage school settings", "Configure school settings and branding", "core", %w[organisation school]),
      Permission.new("schools.create", "Create schools", "Create schools within an authorized organisation", "core", %w[organisation]),
      Permission.new("campuses.manage", "Manage campuses", "Create and edit campuses", "core", %w[organisation school]),
      Permission.new("people.students.manage", "Manage students", "Create and manage student records", "core", %w[organisation school campus]),
      Permission.new("people.staff.manage", "Manage staff", "Create and manage staff records", "core", %w[organisation school campus]),
      Permission.new("people.guardians.manage", "Manage guardians", "Create and manage guardian relationships", "core", %w[organisation school campus]),
      Permission.new("academics.structure.manage", "Manage academic structure", "Manage academic years, periods, education levels, classes and subjects", "core", %w[organisation school campus]),
      Permission.new("people.memberships.read", "View team members", "View membership directory and access details", "core", %w[organisation school]),
      Permission.new("people.memberships.manage", "Manage team members", "Suspend, restore or update memberships within delegated authority", "core", %w[organisation school]),
      Permission.new("people.roles.assign", "Assign roles", "Assign roles within your delegation authority", "core", %w[organisation school]),
      Permission.new("invitations.sms.manage", "Manage SMS invitations", "Invite users by SMS", "core", %w[organisation school]),
      Permission.new("imports.run", "Run imports", "Import institutional data after reviewed preview", "core", %w[organisation school]),
      Permission.new("exports.run", "Run exports", "Export institutional directory data within authorized scope", "core", %w[organisation school campus]),
      Permission.new("audit.read", "Read audit events", "View security-sensitive audit history", "core", %w[organisation school]),

      Permission.new("files.read", "Read institutional files", "Download authorized institutional files", "core", %w[organisation school campus]),
      Permission.new("files.upload", "Upload institutional files", "Upload authorized institutional files", "core", %w[organisation school]),
      Permission.new("tasks.read", "Read background tasks", "Inspect own or authorized background tasks", "core", %w[organisation school]),
      Permission.new("notifications.read", "Read notifications", "View and manage your notifications", "core", %w[organisation school]),
      Permission.new("communications.history.read", "Read communication history", "View authorized institutional delivery history and channel readiness", "core", %w[organisation school campus]),
      Permission.new("communications.preferences.manage", "Manage communication preferences", "Manage institutional communication preference defaults", "core", %w[organisation school]),

      Permission.new("finance.foundation.read", "View accounting records", "View accounting records within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.treasury.read", "View financial accounts", "View financial accounts within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.setup", "Set up an accounting book", "Set up an accounting book within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.configure", "Configure accounts and periods", "Configure accounts and periods within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.prepare", "Prepare and submit journals", "Prepare and submit journals within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.review", "Independently review journals", "Independently review journals within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.post", "Post approved journals", "Post approved journals within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.periods.prepare", "Prepare period decisions", "Prepare period decisions within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.periods.review", "Review period closure", "Review period closure within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.periods.reopen", "Independently review period reopening", "Independently review period reopening within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.foundation.governance", "Manage financial access", "Manage financial access within assigned Finance scopes", "finance", %w[organisation school campus]),
      Permission.new("finance.invoices.manage", "Manage invoices", "Create and manage invoices", "finance", %w[organisation school]),
      Permission.new("finance.payments.collect", "Collect payments", "Record fee collections", "finance", %w[organisation school campus]),
      Permission.new("finance.reports.read", "Read finance reports", "View financial reports", "finance", %w[organisation school]),
      Permission.new("academics.marks.enter", "Enter marks", "Enter assessment marks", "academics", %w[school campus]),
      Permission.new("academics.reports.release", "Release reports", "Release academic reports", "academics", %w[organisation school]),
      # Free Core School week (ED2-07S) — no Timetable entitlement required.
      Permission.new("scheduling.week.manage", "Manage school week", "Configure school operating arrangements and named routines", "core", %w[organisation school]),
      Permission.new("scheduling.week.read", "Read school week", "View school week routines and operating arrangements", "core", %w[organisation school campus]),
      Permission.new("scheduling.week.confirm", "Confirm school week routines", "Confirm valid named routines for operational use", "core", %w[organisation school]),

      Permission.new("timetable.configure", "Configure timetable", "Configure calendars, periods, requirements and availability", "timetable", %w[organisation school]),
      Permission.new("timetable.draft.manage", "Manage timetable drafts", "Edit draft timetables and resolve conflicts", "timetable", %w[organisation school]),
      Permission.new("timetable.generate", "Generate timetables", "Request intelligent timetable generation", "timetable", %w[organisation school]),
      Permission.new("timetable.publish", "Publish timetable", "Publish timetable versions", "timetable", %w[organisation school]),
      Permission.new("timetable.export", "Export timetables", "Export and print timetable views", "timetable", %w[organisation school campus]),
      Permission.new("timetable.read", "Read timetable", "View published timetables", "timetable", %w[organisation school campus]),
      Permission.new("timetable.availability.manage", "Manage teacher availability", "Configure approved teacher availability for scheduling", "timetable", %w[organisation school]),
      Permission.new("timetable.workload.manage", "Manage teacher workload", "Configure teacher workload limits for scheduling", "timetable", %w[organisation school]),
      Permission.new("timetable.facilities.manage", "Manage scheduling facilities", "Configure rooms and facilities for scheduling", "timetable", %w[organisation school]),
      Permission.new("timetable.rules.manage", "Manage scheduling rules", "Configure soft scheduling preferences and fixed activities", "timetable", %w[organisation school]),

      Permission.new("teaching.assignments.read", "View teaching assignments", "View own class and subject teaching assignments", "core", %w[school campus]),
      Permission.new("teaching.roster.read", "View assigned class roster", "View students in classes you teach", "core", %w[school campus]),
      Permission.new("teaching.profile.manage", "Manage teaching profile", "Update personal teaching profile preferences", "core", %w[school campus]),
      Permission.new("family.children.read", "View linked children", "View children linked through verified guardian relationships", "core", %w[school campus]),
      Permission.new("connect.inbox.manage", "Manage Connect inbox", "Operate school inboxes", "connect", %w[organisation school]),
      Permission.new("connect.send", "Send Connect messages", "Send authorized communications", "connect", %w[organisation school campus]),
      Permission.new("attendance.mark", "Mark attendance", "Record attendance", "attendance", %w[school campus]),
      Permission.new("attendance.read", "Read attendance", "View attendance", "attendance", %w[organisation school campus]),
      Permission.new("admissions.review", "Review admissions", "Review applications", "admissions", %w[organisation school]),
      Permission.new("admissions.offer", "Make admissions offers", "Issue offers", "admissions", %w[organisation school]),
      Permission.new("billing.entitlements.manage", "Manage entitlements", "Manage solution entitlements", "commercial", %w[organisation school]),
      # Catalogue browsing and interest management are Core — commercial activation remains ED2-06.
      Permission.new("billing.subscription.read", "Browse solutions", "View solution catalogue, interests and entitlement status", "core", %w[organisation school]),
      # Customer billing self-service is Core-gated by role — not a paid "commercial" SKU.
      Permission.new("billing.subscription.manage", "Manage subscriptions", "Create quotes, checkout and schedule subscription changes", "core", %w[organisation school]),
      Permission.new("billing.invoices.read", "Read subscription invoices", "View Appsentrix subscription invoices and receipts", "core", %w[organisation school]),

      Permission.new("platform.support.access", "Platform support access", "Controlled support access", "platform", %w[platform]),
      Permission.new("platform.institutions.manage", "Manage institutions", "Platform institution administration", "platform", %w[platform]),
      Permission.new("platform.commercial.read", "Read commercial admin", "View Appsentrix commercial catalogue and subscriptions", "platform", %w[platform]),
      Permission.new("platform.commercial.manage", "Manage commercial drafts", "Create draft price books, bundles and promotions", "platform", %w[platform]),
      Permission.new("platform.commercial.publish", "Publish commercial offers", "Publish pricing and purchasable catalogue state", "platform", %w[platform])
    ].freeze

    INDEX = CATALOGUE.index_by(&:key).freeze

    module_function

    def all
      CATALOGUE
    end

    def fetch(key)
      INDEX.fetch(key) { raise Authorization::UnknownPermission, "Unknown permission: #{key}" }
    end

    def known?(key)
      INDEX.key?(key)
    end

    def keys
      INDEX.keys
    end
  end
end

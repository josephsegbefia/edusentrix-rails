# frozen_string_literal: true

module Communications
  # Versioned templates with explicit variable allowlists.
  # Authentication/platform templates are not school-editable.
  class TemplateRegistry
    BUILTINS = {
      "otp.generic" => {
        channel: "sms",
        category: Categories::PLATFORM_ESSENTIAL,
        protection: "authentication",
        body: "Your EduSentrix verification code is {{code}}. It expires in {{ttl_minutes}} minutes.",
        variables: %w[code ttl_minutes]
      },
      "invitation.issued" => {
        channel: "sms",
        category: Categories::PLATFORM_ESSENTIAL,
        protection: "authentication",
        body: "You have been invited to join {{school_name}} on EduSentrix. Open {{action_url}} to continue.",
        variables: %w[school_name action_url recipient_name]
      },
      "invitation.resent" => {
        channel: "sms",
        category: Categories::PLATFORM_ESSENTIAL,
        protection: "authentication",
        body: "Your EduSentrix invitation for {{school_name}} is still waiting. Open the original invitation link to continue.",
        variables: %w[school_name recipient_name]
      },
      "institutional.notice" => {
        channel: "sms",
        category: Categories::TRANSACTIONAL_INSTITUTIONAL,
        protection: "institutional",
        body: "{{school_name}}: {{message}}",
        variables: %w[school_name message recipient_name event_date]
      },
      "institutional.email" => {
        channel: "email",
        category: Categories::TRANSACTIONAL_INSTITUTIONAL,
        protection: "institutional",
        subject: "{{school_name}} update",
        body: "<p>Hello {{recipient_name}},</p><p>{{message}}</p><p><a href=\"{{action_url}}\">Open EduSentrix</a></p>",
        variables: %w[school_name recipient_name message action_url event_date]
      },
      "finance.notice" => {
        channel: "sms",
        category: Categories::TRANSACTIONAL_INSTITUTIONAL,
        protection: "institutional",
        body: "{{school_name}}: a finance update is available. Open {{action_url}} to review securely.",
        variables: %w[school_name action_url recipient_name]
      },
      "connect.broadcast" => {
        channel: "sms",
        category: Categories::COMMERCIAL_OPTIONAL,
        protection: "commercial",
        body: "{{school_name}}: {{message}}",
        variables: %w[school_name message recipient_name action_url]
      }
    }.freeze

    APPROVED_HOST_SUFFIXES = %w[edusentrix.app localhost example.com].freeze

    def resolve(template_key:, channel:, organisation: nil, school: nil)
      key = template_key.to_s
      record = CommunicationTemplate.active.where(key: key, channel: channel)
                                    .order(version: :desc)
                                    .detect { |row| row.applies_to?(organisation: organisation, school: school) }
      return from_record(record) if record

      builtin = BUILTINS[key]
      raise ArgumentError, "unknown template=#{key} channel=#{channel}" unless builtin
      raise ArgumentError, "template channel mismatch" unless builtin[:channel] == channel.to_s

      {
        key: key,
        version: 1,
        channel: builtin[:channel],
        category: builtin[:category],
        protection: builtin[:protection],
        subject_template: builtin[:subject],
        body_template: builtin[:body],
        variable_allowlist: builtin[:variables]
      }
    end

    def render(template_key:, channel:, variables:, organisation: nil, school: nil)
      spec = resolve(template_key: template_key, channel: channel, organisation: organisation, school: school)
      TemplateRenderer.new(spec).render(variables)
    end

    private

    def from_record(record)
      {
        key: record.key,
        version: record.version,
        channel: record.channel,
        category: record.category,
        protection: record.protection,
        subject_template: record.subject_template,
        body_template: record.body_template,
        variable_allowlist: Array(record.variable_allowlist)
      }
    end
  end
end

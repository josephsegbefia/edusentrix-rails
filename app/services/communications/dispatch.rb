# frozen_string_literal: true

module Communications
  # Canonical outbound entry point. Category/solution/channel come from
  # Operations — callers cannot relabel commercial traffic as essential.
  class Dispatch
    class Error < StandardError; end
    class EntitlementRequired < Error; end
    class PolicyRejected < Error; end

    Result = Data.define(:delivery, :category, :channel, :operation_key, :async)

    def self.submit!(operation:, destination: nil, recipient: nil, variables: {}, **kwargs)
      new.submit!(operation: operation, destination: destination, recipient: recipient, variables: variables, **kwargs)
    end

    # Backward-compatible SMS helper used by OTP/invitation call sites.
    def self.sms!(destination:, template_key:, body:, category:, metadata: {}, organisation: nil, school: nil,
                  source: nil, correlation_id: nil, idempotency_key: nil, campus: nil, actor: nil)
      operation_key = infer_legacy_operation!(template_key: template_key, category: category)
      operation = Operations.fetch!(operation_key)
      raise ArgumentError, "legacy category mismatch" unless operation.category == Categories.assert!(category)

      new.submit!(
        operation: operation_key,
        destination: destination,
        body: body,
        organisation: organisation,
        school: school,
        campus: campus,
        actor: actor,
        source: source,
        correlation_id: correlation_id,
        idempotency_key: idempotency_key,
        metadata: metadata,
        template_key_override: template_key
      )
    end

    def self.infer_legacy_operation!(template_key:, category:)
      key = template_key.to_s
      return "auth.otp.issue" if key.start_with?("otp.")
      return "auth.invitation.issue" if key == "invitation.issued"
      return "auth.invitation.resend" if key == "invitation.resent"
      return "connect.commercial.send" if Categories.assert!(category) == Categories::COMMERCIAL_OPTIONAL
      return "finance.transactional.notice" if key.start_with?("finance.")

      "core.institutional.notice"
    end

    def submit!(
      operation:,
      destination: nil,
      recipient: nil,
      variables: {},
      body: nil,
      organisation: nil,
      school: nil,
      campus: nil,
      actor: nil,
      source: nil,
      correlation_id: nil,
      idempotency_key: nil,
      scheduled_for: nil,
      metadata: {},
      template_key_override: nil
    )
      op = Operations.fetch!(operation)
      assert_commercial_allowed!(op, organisation: organisation, school: school)

      dest = destination.presence || recipient&.destination
      raise ArgumentError, "destination required" if dest.blank?

      if idempotency_key.present?
        existing = CommunicationDelivery.find_by(idempotency_key: idempotency_key)
        return Result.new(delivery: existing, category: op.category, channel: op.channel, operation_key: op.key, async: false) if existing
      end

      template_key = template_key_override.presence || op.template_key || infer_template_from_metadata(metadata)
      rendered = if body.present?
        { body: body, subject: nil, template_version: "inline", template_key: template_key }
      else
        TemplateRegistry.new.render(
          template_key: template_key,
          channel: op.channel,
          variables: variables,
          organisation: organisation,
          school: school
        )
      end

      if suppressed?(op, organisation: organisation, school: school, destination: dest, actor: actor)
        delivery = create_delivery!(
          op: op, destination: dest, rendered: rendered, organisation: organisation, school: school,
          campus: campus, actor: actor, source: source, correlation_id: correlation_id,
          idempotency_key: idempotency_key, scheduled_for: scheduled_for, metadata: metadata,
          status: "suppressed", failure_class: FailureClassifier::POLICY_REJECTION
        )
        return Result.new(delivery: delivery, category: op.category, channel: op.channel, operation_key: op.key, async: false)
      end

      initial_status = if scheduled_for.present? && scheduled_for > Time.current
        "scheduled"
      elsif op.sync || op.channel == "in_app"
        "pending"
      else
        "queued"
      end

      delivery = create_delivery!(
        op: op, destination: dest, rendered: rendered, organisation: organisation, school: school,
        campus: campus, actor: actor, source: source, correlation_id: correlation_id,
        idempotency_key: idempotency_key, scheduled_for: scheduled_for, metadata: metadata,
        status: initial_status
      )
      delivery.encrypt_body!(rendered[:body])
      delivery.save!

      if op.channel == "in_app"
        bridge_in_app!(delivery, rendered, organisation: organisation, school: school, actor: actor)
        return Result.new(delivery: delivery.reload, category: op.category, channel: op.channel, operation_key: op.key, async: false)
      end

      if initial_status == "scheduled"
        Communications::DeliverJob.set(wait_until: scheduled_for).perform_later(delivery.id)
        return Result.new(delivery: delivery, category: op.category, channel: op.channel, operation_key: op.key, async: true)
      end

      if op.sync
        Executor.new.perform!(delivery)
        return Result.new(delivery: delivery.reload, category: op.category, channel: op.channel, operation_key: op.key, async: false)
      end

      DeliveryLifecycle.transition!(delivery, to: "queued", attrs: { available_at: Time.current }) if delivery.status == "pending"
      Communications::DeliverJob.perform_later(delivery.id)
      Result.new(delivery: delivery.reload, category: op.category, channel: op.channel, operation_key: op.key, async: true)
    end

    private

    def infer_template_from_metadata(metadata)
      metadata["template_key"] || metadata[:template_key] || "institutional.notice"
    end

    def assert_commercial_allowed!(operation, organisation:, school:)
      return unless operation.requires_connect || Categories.requires_connect_entitlement?(operation.category)
      raise EntitlementRequired, "commercial messaging requires an organisation context" if organisation.blank?

      entitled = Entitlements::Gate.enabled?(:connect, organisation: organisation, school: school)
      raise EntitlementRequired, "commercial messaging requires an active Connect entitlement" unless entitled
    end

    def suppressed?(operation, organisation:, school:, destination:, actor:)
      return false if Categories.platform_essential?(operation.category)
      return true if organisation && CommunicationSuppression.active_for?(channel: operation.channel, destination: destination, organisation: organisation)
      return true if organisation && CommunicationPreference.blocks?(
        organisation: organisation, school: school, user: actor, destination: destination,
        channel: operation.channel, category: operation.category
      )

      false
    end

    def create_delivery!(op:, destination:, rendered:, organisation:, school:, campus:, actor:, source:, correlation_id:, idempotency_key:, scheduled_for:, metadata:, status:, failure_class: nil)
      meta = metadata.deep_dup.stringify_keys
      LedgerAttributes::SECRET_KEYS.each { |key| meta.delete(key) }
      %w[organisation_id school_id category source_type source_id correlation_id idempotency_key].each { |key| meta.delete(key) }

      CommunicationDelivery.create!(
        channel: op.channel,
        destination: destination,
        template_key: rendered[:template_key],
        template_version: rendered[:template_version],
        status: status,
        category: op.category,
        operation_key: op.key,
        source_solution: op.source_solution,
        organisation_id: organisation&.id,
        school_id: school&.id,
        campus_id: campus&.id,
        actor_id: actor&.id,
        source_type: source&.class&.name,
        source_id: source&.id,
        correlation_id: correlation_id.presence || Current.request_id,
        idempotency_key: idempotency_key,
        scheduled_for: scheduled_for,
        available_at: (status == "queued" ? Time.current : nil),
        failure_class: failure_class,
        metadata: meta,
        secure_payload: SecurePayload.encrypt(
          metadata[:inspection_code] || metadata["inspection_code"] ||
          metadata[:inspection_token] || metadata["inspection_token"]
        )
      )
    end

    def bridge_in_app!(delivery, rendered, organisation:, school:, actor:)
      if actor.present?
        Notifications::Creator.new.create!(
          recipient: actor,
          organisation: organisation,
          school: school,
          title: rendered[:subject].presence || "EduSentrix update",
          body: rendered[:body].to_s.truncate(280),
          category: "communication",
          publish_event: true
        )
      end
      DeliveryLifecycle.transition!(delivery, to: "simulated", attrs: { provider: "in_app", terminal_at: Time.current })
    end
  end
end

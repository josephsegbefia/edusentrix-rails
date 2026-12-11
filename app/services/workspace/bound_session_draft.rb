# frozen_string_literal: true

module Workspace
  class BoundSessionDraft
    class Stale < StandardError; end

    DEFAULT_TTL = 6.hours
    ENVELOPE_KEYS = %w[
      payload actor_id membership_id organisation_id school_id campus_id revision expires_at workflow
    ].freeze

    class << self
      def store!(session, key, payload, context:, workflow: nil, expires_at: nil)
        context = normalize_context(context, workflow: workflow)
        envelope = load_envelope(session, key)
        revision = envelope.present? && binding_matches?(envelope, context) ? envelope.fetch("revision", 0).to_i + 1 : 1
        expires_at ||= Time.current + DEFAULT_TTL

        session[key] = context.merge(
          "payload" => deep_stringify(payload),
          "revision" => revision,
          "expires_at" => expires_at.iso8601(6)
        )
        session[key]["payload"]
      end

      def load!(session, key, context:)
        envelope = load_envelope(session, key)
        return {} if envelope.blank?

        unless binding_matches?(envelope, normalize_context(context)) && !expired?(envelope)
          clear!(session, key)
          return {}
        end

        envelope.fetch("payload", {}).deep_stringify_keys
      end

      def fetch_for_completion!(session, key, context:)
        envelope = load_envelope(session, key)
        raise Stale, "No draft in progress. Start again." if envelope.blank?

        unless binding_matches?(envelope, normalize_context(context))
          clear!(session, key)
          raise Stale, "This draft is not valid for your current school context. Start again."
        end

        if expired?(envelope)
          clear!(session, key)
          raise Stale, "This draft has expired. Start again."
        end

        envelope.fetch("payload", {}).deep_stringify_keys
      end

      def clear!(session, key)
        session.delete(key)
        nil
      end

      def store_bucket!(session, bucket_key, item_key, payload, context:, workflow: nil, expires_at: nil)
        bucket = (session[bucket_key] || {}).deep_stringify_keys
        item_key = item_key.to_s
        nested_session = SessionBucket.new(bucket, item_key)
        store!(nested_session, :item, payload, context: context, workflow: workflow, expires_at: expires_at)
        persist_bucket!(session, bucket_key, nested_session.bucket)
        nested_session.bucket[item_key]
      end

      def load_bucket!(session, bucket_key, item_key, context:)
        bucket = (session[bucket_key] || {}).deep_stringify_keys
        item_key = item_key.to_s
        nested_session = SessionBucket.new(bucket, item_key)
        payload = load!(nested_session, :item, context: context)
        persist_bucket!(session, bucket_key, nested_session.bucket)
        payload
      end

      def fetch_bucket_for_completion!(session, bucket_key, item_key, context:)
        bucket = (session[bucket_key] || {}).deep_stringify_keys
        item_key = item_key.to_s
        nested_session = SessionBucket.new(bucket, item_key)
        payload = fetch_for_completion!(nested_session, :item, context: context)
        persist_bucket!(session, bucket_key, nested_session.bucket)
        payload
      end

      def clear_bucket!(session, bucket_key, item_key)
        bucket = (session[bucket_key] || {}).deep_stringify_keys
        bucket.delete(item_key.to_s)
        persist_bucket!(session, bucket_key, bucket)
        nil
      end

      def context_from(actor:, membership:, organisation:, school:, campus: nil, workflow: nil)
        {
          actor_id: actor.id,
          membership_id: membership.id,
          organisation_id: organisation.id,
          school_id: school.id,
          campus_id: campus&.id,
          workflow: workflow
        }
      end

      private

      def load_envelope(session, key)
        raw = session[key]
        return nil if raw.blank?

        raw = raw.deep_stringify_keys
        return raw if envelope_shape?(raw)

        # Legacy session drafts stored the payload at the top level.
        { "payload" => raw }
      end

      def envelope_shape?(raw)
        raw.key?("payload") && (raw.keys - ENVELOPE_KEYS).empty?
      end

      def normalize_context(context, workflow: nil)
        ctx = context.deep_symbolize_keys
        ctx[:workflow] = workflow if workflow.present?
        {
          "actor_id" => ctx[:actor_id],
          "membership_id" => ctx[:membership_id],
          "organisation_id" => ctx[:organisation_id],
          "school_id" => ctx[:school_id],
          "campus_id" => ctx[:campus_id],
          "workflow" => ctx[:workflow]
        }.compact
      end

      def binding_matches?(envelope, context)
        normalize_context(context).all? do |field, value|
          next true if value.nil?

          envelope[field].to_s == value.to_s
        end
      end

      def expired?(envelope)
        raw = envelope["expires_at"]
        return false if raw.blank?

        Time.zone.parse(raw.to_s) < Time.current
      rescue ArgumentError
        false
      end

      def persist_bucket!(session, bucket_key, bucket)
        if bucket.blank?
          session.delete(bucket_key)
        else
          session[bucket_key] = bucket
        end
      end

      def deep_stringify(value)
        case value
        when Hash
          value.deep_stringify_keys
        when Array
          value.map { |row| deep_stringify(row) }
        else
          value
        end
      end

      class SessionBucket
        attr_reader :bucket

        def initialize(bucket, item_key)
          @bucket = bucket
          @item_key = item_key
        end

        def [](key)
          return bucket[@item_key] if key.to_sym == :item

          bucket[key]
        end

        def []=(key, value)
          if key.to_sym == :item
            bucket[@item_key] = value
          else
            bucket[key] = value
          end
        end

        def delete(key)
          return bucket.delete(@item_key) if key.to_sym == :item

          bucket.delete(key)
        end
      end
    end
  end
end
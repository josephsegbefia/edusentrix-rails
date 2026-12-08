# frozen_string_literal: true

# School-scoped realtime stream. Minimal envelopes only; clients re-fetch.
class InstitutionStreamChannel < ApplicationCable::Channel
  def subscribed
    school_id = params[:school_id].to_s
    authorizer = Cable::SubscriptionAuthorizer.new(
      user: current_user,
      membership: current_membership
    )

    unless authorizer.allow_school_stream?(school_id)
      reject
      return
    end

    stream_from stream_name(school_id)
  end

  def unsubscribed
    stop_all_streams
  end

  # Client requests missed events after reconnect (stream_seq cursor).
  def reconcile(data)
    school_id = params[:school_id].to_s
    authorizer = Cable::SubscriptionAuthorizer.new(
      user: current_user,
      membership: current_membership
    )
    return unless authorizer.allow_school_stream?(school_id)

    after_seq = data["after_seq"].to_i
    events = OutboxEvent
      .where(school_id: school_id, delivery_status: "delivered")
      .where("stream_seq > ?", after_seq)
      .order(:stream_seq)
      .limit(100)

    broadcaster = Events::RealtimeBroadcaster.new
    transmit({
      "type" => "reconcile",
      "events" => events.map { |e| broadcaster.envelope_for(e) }
    })

  end

  def self.stream_name(school_id)
    "institution_stream:school:#{school_id}"
  end

  private

  def stream_name(school_id)
    self.class.stream_name(school_id)
  end
end

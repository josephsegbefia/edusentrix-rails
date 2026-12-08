# frozen_string_literal: true

require "test_helper"

class EventsOutboxTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @graph = build_org_graph!
    @user = create_user!(name: "Outbox Actor", email: "outbox@example.test")
    @membership = create_membership!(
      user: @user,
      organisation: @graph[:org_a],
      scope_type: "school",
      school: @graph[:school_a1],
      roles: %w[school_administrator]
    )
    Current.establish!(
      actor: @user,
      membership: @membership,
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      request_id: "req-outbox-1"
    )
  end

  test "domain mutation and outbox event persist atomically" do
    event = nil
    ActiveRecord::Base.transaction do
      @graph[:school_a1].update!(display_name: "School A1 Renamed")
      event = Events::OutboxPublisher.new.publish!(
        event_type: "platform.demo.ping",
        organisation: @graph[:org_a],
        school: @graph[:school_a1],
        actor: @user,
        payload: { "note" => "atomic" }
      )
    end

    assert event.persisted?
    assert_equal "pending", event.delivery_status
    assert_equal "School A1 Renamed", @graph[:school_a1].reload.display_name
    assert_equal 1, event.stream_seq
  end

  test "rolled back transaction never produces deliverable events" do
    assert_no_difference -> { OutboxEvent.count } do
      begin
        ActiveRecord::Base.transaction do
          Events::OutboxPublisher.new.publish!(
            event_type: "platform.demo.ping",
            organisation: @graph[:org_a],
            school: @graph[:school_a1],
            actor: @user,
            payload: { "note" => "rollback" }
          )
          raise ActiveRecord::Rollback
        end
      end
    end
  end

  test "concurrent claimers do not double-claim the same event" do
    event = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      payload: { "note" => "claim" }
    )

    claimed_ids = Queue.new
    threads = 2.times.map do |i|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ids = Events::OutboxClaimer.new(worker_id: "w#{i}").claim!.map(&:id)
          ids.each { |id| claimed_ids << id }
        end
      end
    end
    threads.each(&:join)

    ids = []
    ids << claimed_ids.pop until claimed_ids.empty?
    assert_equal 1, ids.count(event.id)
    assert_equal "claimed", event.reload.delivery_status
  end


  test "duplicate consumer processing is idempotent" do
    event = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user
    )

    consumer = Events::IdempotentConsumer.new(consumer_key: "demo-consumer")
    calls = 0
    first = consumer.process(event_id: event.event_id) { calls += 1 }
    second = consumer.process(event_id: event.event_id) { calls += 1 }

    assert_kind_of EventProcessingReceipt, first
    assert_equal :duplicate, second
    assert_equal 1, calls
  end

  test "retry and failure recovery moves event through failed then dead" do
    claimer = Events::OutboxClaimer.new(worker_id: "retry-worker")

    retryable = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      payload: { "n" => "retry" }
    )
    retryable.update!(delivery_status: "claimed", attempt_count: 1)
    claimer.mark_failed!(retryable, "boom")
    assert_equal "failed", retryable.reload.delivery_status
    assert retryable.available_at > Time.current

    dead = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user,
      payload: { "n" => "dead" }
    )
    dead.update!(delivery_status: "claimed", attempt_count: Events::OutboxClaimer::MAX_ATTEMPTS)
    claimer.mark_failed!(dead, "boom")
    assert_equal "dead", dead.reload.delivery_status
  end


  test "dispatcher marks delivered after broadcast" do
    event = Events::OutboxPublisher.new.publish!(
      event_type: "platform.demo.ping",
      organisation: @graph[:org_a],
      school: @graph[:school_a1],
      actor: @user
    )

    Events::Dispatcher.new.dispatch_batch!
    assert_equal "delivered", event.reload.delivery_status
  end
end

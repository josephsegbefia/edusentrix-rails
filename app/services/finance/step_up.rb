# frozen_string_literal: true

module Finance
  module StepUp
    Verified = Data.define(:actor_id, :request_id, :version, :verified_at)

    def self.verify!(actor:, request:, challenge_id:, code:)
      challenge = OtpChallenge.find_by(id: challenge_id, user_id: actor.id, purpose: "step_up")
      unless challenge && actor.phone_verified? && challenge.destination_e164 == actor.primary_phone_e164
        raise Auth::StepUp::Required, "Request a fresh verification code for this decision."
      end

      Auth::StepUp.ensure!(action: "finance.authority.change", user: actor, challenge_id: challenge.id, code: code)
      Verified.new(actor.id, request.id, request.version, Time.current)
    end

    def self.valid?(proof, actor, request)
      proof.is_a?(Verified) && proof.actor_id == actor.id && proof.request_id == request.id &&
        proof.version == request.version && proof.verified_at >= Auth::StepUp::WINDOW.ago
    end
  end
end

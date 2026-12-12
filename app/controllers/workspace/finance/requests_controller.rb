# frozen_string_literal: true

module Workspace
  module Finance
    class RequestsController < BaseController
      before_action :require_book!
      before_action :load_request, only: %i[show edit update transition verify_identity evidence]

      def index
        raise ::Finance::Access::Denied unless finance_allowed?("read") || finance_allowed?("governance")

        @requests = @book.requests.includes(:maker, :assignee).order(created_at: :desc)
        @requests = @requests.where.not(kind: ::Finance::Request::GOVERNANCE_KINDS) unless finance_allowed?("governance")
        @requests = @requests.where(kind: ::Finance::Request::GOVERNANCE_KINDS) unless finance_allowed?("read")
        @requests = @requests.where(status: params[:status]) if params[:status].present?
        @requests = @requests.limit(100)
      end

      def show
        @review_allowed = workflow.review_allowed?(@access, @request)
        @eligible_memberships = eligible_memberships if finance_allowed?("governance")
        @audit_events = AuditEvent.where(school_id: current_school.id, resource_type: "Finance::Request", resource_id: @request.id)
          .where("action LIKE 'finance.%'").includes(:actor).order(occurred_at: :desc)
      end

      def new
        @request = @book.requests.new(kind: params[:kind].presence || "manual")
        authorize_preparation!
        prepare_form
      end

      def edit
        authorize_preparation!
        prepare_form
        render :new
      end

      def create
        @request = @book.requests.new(kind: params.dig(:finance_request, :kind))
        authorize_preparation!
        save_request
      end

      def update
        authorize_preparation!
        save_request
      end

      def transition
        version = params[:version]
        decision = params[:decision]
        case decision
        when "submit" then workflow.submit!(@request, version: version)
        when "withdraw" then workflow.withdraw!(@request, version: version)
        when "execute" then workflow.execute!(@request, version: version)
        when "assign"
          workflow.assign!(@request, version: version, membership_id: params[:membership_id], due_on: params[:due_on], priority: params[:priority])
        when "under_review", "changes_requested", "rejected", "approved"
          proof = verify_code! if decision == "approved" && @request.governance?
          workflow.review!(@request, version: version, decision: decision, note: params[:note], step_up: proof)
        else raise ::Finance::Workflow::Invalid, "Unknown request action."
        end
        redirect_to workspace_finance_request_path(@request), notice: "Request updated.", status: :see_other
      end

      def verify_identity
        verify_eligibility!
        unless current_user.phone_verified?
          raise Auth::StepUp::Required, "A verified mobile number is required for access decisions."
        end
        challenge = Auth::OtpIssuer.new.issue!(destination: current_user.primary_phone_e164, purpose: "step_up", user: current_user, request: request)
        session[:finance_verification] = { "challenge_id" => challenge.id, "request_id" => @request.id, "version" => @request.version }
        redirect_to workspace_finance_request_path(@request), notice: "A code has been requested for your verified mobile number.", status: :see_other
      end

      def evidence
        file = @request.evidence
        unless file&.purpose == "finance_evidence" && file.school_id == current_school.id &&
            file.organisation_id == current_organisation.id && file.status == "available" && file.document.attached?
          raise ActiveRecord::RecordNotFound
        end

        data = file.document.download
        ::Finance::Audit.record!(@access, @book, "evidence.downloaded", @request, metadata: { evidence_id: file.id })
        send_data data, filename: file.original_filename, type: file.content_type, disposition: "attachment"
      end

      private

      def workflow
        @workflow ||= ::Finance::Workflow.new(@access, @book)
      end

      def load_request
        @request = @book.requests.find(params[:id])
        @access.authorize!(workflow.view_permission(@request), book: @book)
      end

      def authorize_preparation!
        kind = @request.kind
        permission = if kind.in?(::Finance::Request::GOVERNANCE_KINDS)
          "governance"
        elsif kind.in?(::Finance::Request::PERIOD_KINDS)
          "periods.prepare"
        elsif kind.in?(::Finance::Request::JOURNAL_KINDS)
          "prepare"
        end
        @access.authorize!(permission, book: @book)
        raise ::Finance::Access::Denied if @request.persisted? && @request.maker_id != current_user.id
      end

      def prepare_form
        @accounts = @book.accounts.where(active: true, posting: true).order(:code)
        @eligible_memberships = eligible_memberships if finance_allowed?("governance")
        @payload = @request.payload.merge(params.permit(:period_id, :reversal_of_id, :grant_id).to_h)
      end

      def eligible_memberships
        ::Finance::Access.eligible_staff(@book).includes(:user).to_a.sort_by { |member| member.user.display_name.downcase }
      end

      def save_request
        source = params.require(:finance_request)
        input = source.permit(:reason, :version, :posting_on, :source_reference, :period_id,
          :reversal_of_id, :grant_id, :membership_id, :campus_id, :treasury_account_id, :approval_limit,
          :period_reopen, :attachment, permissions: [], lines: %i[account_id side amount])
        input[:role] = source[:role].to_s if @request.kind == "grant_access"
        updated = ::Finance::Request.transaction do
          attached = if input[:attachment]
            ::Finance::Evidence.store!(input[:attachment], @access)
          else
            @request.evidence
          end
          workflow.prepare!(kind: @request.kind, reason: input[:reason], input: input.to_h,
            evidence: attached, request: @request.persisted? ? @request : nil, version: input[:version])
        end
        redirect_to workspace_finance_request_path(updated), notice: "Draft prepared. Review it before submitting.", status: :see_other
      rescue ::Finance::Workflow::Invalid, ArgumentError, ActiveRecord::RecordInvalid => error
        @request.reason = input[:reason]
        prepare_form
        @payload = @payload.merge(input.except(:attachment).to_h)
        flash.now[:alert] = error.message
        render :new, status: :unprocessable_entity
      end

      def verify_eligibility!
        unless @request.governance? && @request.status.in?(%w[submitted under_review]) && workflow.review_allowed?(@access, @request)
          raise ::Finance::Access::Denied
        end
      end

      def verify_code!
        verify_eligibility!
        challenge = session[:finance_verification]
        unless challenge && challenge["request_id"] == @request.id && challenge["version"] == @request.version &&
            params[:version].to_s == @request.version.to_s
          raise Auth::StepUp::Required, "Request a code for the current version."
        end

        proof = ::Finance::StepUp.verify!(actor: current_user, request: @request, challenge_id: challenge["challenge_id"], code: params[:otp_code])
        session.delete(:finance_verification)
        proof
      end

      def finance_error_path
        @request&.persisted? ? workspace_finance_request_path(@request) : super
      end
    end
  end
end

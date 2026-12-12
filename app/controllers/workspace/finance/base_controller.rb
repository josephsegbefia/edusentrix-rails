# frozen_string_literal: true

module Workspace
  module Finance
    class BaseController < Workspace::BaseController
      before_action :establish_finance_access
      rescue_from ::Finance::Access::Denied, with: :deny_finance
      rescue_from ::Finance::Workflow::Invalid, ArgumentError, ActiveRecord::RecordInvalid,
        ActiveRecord::RecordNotUnique, ActiveRecord::StatementInvalid, Auth::StepUp::Required,
        Auth::OtpIssuer::IssueError, with: :show_finance_error

      helper_method :finance_allowed?, :money, :finance_permission_label

      private

      def establish_finance_access
        @access = ::Finance::Access.new(actor: current_user, membership: current_membership, school: current_school)
        raise ::Finance::Access::Denied unless @access.visible?

        response.headers["Cache-Control"] = "private, no-store"
        @book = ::Finance::Book.for_school(current_school)
      end

      def require_book!
        raise ActiveRecord::RecordNotFound unless @book
      end

      def finance_allowed?(permission, **scope)
        @access.allows?(permission, book: @book, **scope)
      end

      def money(amount)
        ::Finance::Money.format(amount, currency: @book.currency, precision: @book.currency_precision)
      end

      def finance_permission_label(key)
        Authorization::PermissionCatalogue.fetch("finance.foundation.#{key}").name
      end

      def deny_finance(_error)
        # HTML document navigations fall back to Core. Fetch/XHR probes stay forbidden.
        if request.get? && request.format.html? && request.headers["Sec-Fetch-Mode"].to_s != "cors"
          redirect_to workspace_path, alert: "Finance is not available in this school context.", status: :see_other
        else
          head :forbidden
        end
      end

      def show_finance_error(error)
        message = if error.is_a?(ActiveRecord::StatementInvalid)
          "The change could not be saved. Check that the dates and references do not duplicate existing records."
        elsif error.is_a?(ActiveRecord::RecordInvalid)
          error.record.errors.full_messages.to_sentence
        else
          error.message
        end
        redirect_to finance_error_path, alert: message, status: :see_other
      end

      def finance_error_path
        workspace_finance_root_path
      end
    end
  end
end

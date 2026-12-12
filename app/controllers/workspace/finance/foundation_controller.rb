# frozen_string_literal: true

module Workspace
  module Finance
    class FoundationController < BaseController
      before_action :require_book!, except: %i[show setup]

      def show
        return unless @book

        @accounts = @book.accounts.includes(:parent).order(:code).to_a if finance_allowed?("read")
        @treasury_accounts = @book.treasury_accounts.includes(:account, :campus).order(:name).select do |account|
          finance_allowed?("treasury.read", treasury: account)
        end
        visible_accounts = Array(@accounts).map(&:id) | @treasury_accounts.map(&:account_id)
        @balances = ::Finance::Line.where(book: @book, account_id: visible_accounts)
          .joins(:journal).merge(::Finance::Journal.posted)
          .group(:account_id).sum(Arel.sql("CASE WHEN finance_lines.side = 'debit' THEN finance_lines.amount_minor ELSE -finance_lines.amount_minor END"))
        if finance_allowed?("read")
          @periods = @book.periods.order(starts_on: :desc)
          @journals = @book.journals.posted.includes(:request).order(posting_on: :desc, created_at: :desc).limit(50)
        end
        return unless finance_allowed?("governance")

        @grants = @book.grants.includes(:campus, :treasury_account, membership: :user).order(created_at: :desc)
      end

      def setup
        input = params.require(:book).permit(:legal_name, :country, :financial_year_start, :use_template)
        ::Finance::Setup.new(@access).create!(legal_name: input[:legal_name], country: input[:country],
          financial_year_start: input[:financial_year_start].to_s, use_template: input[:use_template] == "1")
        redirect_to workspace_finance_root_path, notice: "Accounting book created.", status: :see_other
      end

      def create_account
        input = params.require(:account).permit(:code, :name, :classification, :posting, :usage, :parent_id)
        mutate("account.created") { @book.accounts.create!(input) }
      end

      def account_status
        mutate("account.status") do
          account = @book.accounts.find(params[:id])
          if account.active && @book.treasury_accounts.where(account: account, status: "unverified").exists?
            raise ArgumentError, "Archive the linked financial account first."
          end
          account.update!(active: !account.active)
          account
        end
      end

      def create_treasury_account
        source = params.require(:treasury_account)
        input = source.permit(:name, :kind, :institution, :identifier_suffix, :restricted)
        input[:identifier_suffix] = input[:identifier_suffix].presence
        mutate("treasury_account.created") do
          account = @book.accounts.find(source[:account_id])
          campus = current_school.campuses.active.find(source[:campus_id]) if source[:campus_id].present?
          @book.treasury_accounts.create!(input.merge(account: account, campus: campus))
        end
      end

      def archive_treasury_account
        mutate("treasury_account.archived") do
          account = @book.treasury_accounts.find(params[:id])
          account.update!(status: "archived")
          account
        end
      end

      def create_period
        input = params.require(:period).permit(:starts_on, :ends_on)
        starts_on = Date.iso8601(input[:starts_on].to_s)
        ends_on = Date.iso8601(input[:ends_on].to_s)
        raise ArgumentError, "The period cannot start before the book opens." if starts_on < @book.financial_year_start

        mutate("period.created") { @book.periods.create!(starts_on: starts_on, ends_on: ends_on) }
      end

      private

      def mutate(action)
        @access.authorize!("configure", book: @book)
        @book.with_lock do
          @access.authorize!("configure", book: @book)
          resource = yield
          ::Finance::Audit.record!(@access, @book, action, resource)
        end
        redirect_to workspace_finance_root_path, notice: "Change saved.", status: :see_other
      end
    end
  end
end

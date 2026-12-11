# frozen_string_literal: true

module Platform
  module Commercial
    class PriceBooksController < Platform::BaseController
      def index
        return unless authorize_platform!("platform.commercial.read")

        @price_books = ::Commercial::PriceBook.order(created_at: :desc)
      end

      def show
        return unless authorize_platform!("platform.commercial.read")

        @price_book = ::Commercial::PriceBook.find(params[:id])
        @prices = @price_book.prices.order(:solution_key, :size_band)
      end

      def load_ghana_draft
        return unless authorize_platform!("platform.commercial.manage")

        book = ::Commercial::DraftPriceBookLoader.load_ghana_draft!
        redirect_to platform_commercial_price_book_path(book), notice: "Ghana draft price book loaded as unpublished draft."
      end

      def publish
        return unless authorize_platform!("platform.commercial.publish")

        require_publish_authority!
      rescue Auth::StepUp::Disabled => error
        redirect_to platform_commercial_price_books_path, alert: error.message
      end
    end
  end
end

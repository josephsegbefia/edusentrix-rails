# frozen_string_literal: true

module Finance
  class Setup
    def initialize(access)
      @access = access
    end

    def create!(legal_name:, country:, financial_year_start:, use_template:)
      @access.authorize!("setup")
      profile = Configuration.fetch(country)
      starts_on = Date.iso8601(financial_year_start)
      raise ArgumentError, "Choose a valid financial year start." unless starts_on.year.between?(1900, 2200)

      @access.school.with_lock do
        @access.authorize!("setup")
        raise ArgumentError, "This school already has an accounting book." if Book.for_school(@access.school)

        entity = Entity.create!(school: @access.school, legal_name: legal_name.to_s.strip)
        book = Book.create!(entity: entity, country: country, currency: profile.currency,
          currency_precision: profile.precision, configuration_version: profile.version, financial_year_start: starts_on)
        book.periods.create!(starts_on: starts_on, ends_on: starts_on.next_year - 1.day)
        if use_template
          Configuration::PROPOSED_ACCOUNTS.each do |code, name, classification, usage|
            book.accounts.create!(code: code, name: name, classification: classification, usage: usage)
          end
        end
        Audit.record!(@access, book, "setup", book, metadata: { template_confirmed: use_template, profile: profile.version })
        book
      end
    end
  end
end

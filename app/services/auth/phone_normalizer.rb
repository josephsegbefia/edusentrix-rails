# frozen_string_literal: true

module Auth
  # Server-side E.164 normalization using country calling-code packs (Ghana-first).
  # Not libphonenumber — best-effort national input normalization aligned with es/phone_meta.js.
  class PhoneNormalizer
    CountryPack = Data.define(:iso2, :dial)

    PACKS = [
      CountryPack.new("GH", "233"),
      CountryPack.new("NG", "234"),
      CountryPack.new("KE", "254"),
      CountryPack.new("ZA", "27"),
      CountryPack.new("EG", "20"),
      CountryPack.new("US", "1"),
      CountryPack.new("CA", "1"),
      CountryPack.new("GB", "44"),
      CountryPack.new("IE", "353"),
      CountryPack.new("FR", "33"),
      CountryPack.new("DE", "49"),
      CountryPack.new("NL", "31"),
      CountryPack.new("BE", "32"),
      CountryPack.new("ES", "34"),
      CountryPack.new("IT", "39"),
      CountryPack.new("PT", "351"),
      CountryPack.new("IN", "91"),
      CountryPack.new("PK", "92"),
      CountryPack.new("AE", "971"),
      CountryPack.new("SA", "966"),
      CountryPack.new("CN", "86"),
      CountryPack.new("JP", "81"),
      CountryPack.new("AU", "61"),
      CountryPack.new("NZ", "64"),
      CountryPack.new("BR", "55"),
      CountryPack.new("MX", "52")
    ].freeze

    E164_FORMAT = /\A\+[1-9]\d{7,14}\z/

    class InvalidPhoneError < StandardError; end

    def self.normalize!(input, country_code: default_country_code)
      new(country_code: country_code).normalize!(input)
    end

    def self.normalize(input, country_code: default_country_code)
      normalize!(input, country_code: country_code)
    rescue InvalidPhoneError
      nil
    end

    def self.default_country_code
      ENV.fetch("AUTH_DEFAULT_PHONE_COUNTRY", "GH").to_s.upcase
    end

    def initialize(country_code: self.class.default_country_code)
      @default_iso2 = country_code.to_s.upcase
    end

    def normalize!(input)
      raw = input.to_s.strip
      raise InvalidPhoneError, "blank" if raw.blank?

      if raw.start_with?("+")
        e164 = normalize_international(raw)
        pack = pack_for_e164(e164) || pack_for_iso2(@default_iso2)
        raise InvalidPhoneError, "invalid E.164" unless e164.match?(E164_FORMAT)

        return NormalizedPhone.new(e164: e164, country_code: pack.iso2)
      end

      digits = raw.gsub(/\D/, "")
      raise InvalidPhoneError, "no digits" if digits.blank?

      if digits.length > 10 && !digits.start_with?("0")
        candidate = "+#{digits}"
        if candidate.match?(E164_FORMAT) && pack_for_e164(candidate)
          pack = pack_for_e164(candidate)
          return NormalizedPhone.new(e164: candidate, country_code: pack.iso2)
        end
      end

      iso2 = @default_iso2
      pack = pack_for_iso2(iso2) || PACKS.first
      national = digits.sub(/\A0+/, "")
      raise InvalidPhoneError, "invalid national number" if national.blank?

      e164 = "+#{pack.dial}#{national}"
      raise InvalidPhoneError, "invalid E.164" unless e164.match?(E164_FORMAT)

      NormalizedPhone.new(e164: e164, country_code: pack.iso2)
    end

    NormalizedPhone = Data.define(:e164, :country_code)

    private

    def normalize_international(value)
      digits = value.gsub(/[^\d+]/, "")
      digits = "+#{digits.delete_prefix("+").gsub(/\D/, "")}"
      digits
    end

    def pack_for_iso2(iso2)
      PACKS.find { |pack| pack.iso2 == iso2 }
    end

    def pack_for_e164(e164)
      PACKS.sort_by { |pack| -pack.dial.length }.find { |pack| e164.start_with?("+#{pack.dial}") }
    end
  end
end
# frozen_string_literal: true

module Communications
  # Safe mustache-style substitution with allowlisted variables only.
  # No ERB / code evaluation. HTML escaping for email bodies.
  class TemplateRenderer
    TOKEN = /\{\{\s*([a-z0-9_]+)\s*\}\}/i

    def initialize(spec)
      @spec = spec
      @allowlist = Array(spec[:variable_allowlist]).map(&:to_s)
    end

    def render(variables)
      vars = stringify(variables)
      validate!(vars)

      body = substitute(@spec[:body_template], vars, html: @spec[:channel] == "email")
      subject = @spec[:subject_template].present? ? substitute(@spec[:subject_template], vars, html: false) : nil
      validate_action_url!(vars["action_url"]) if vars.key?("action_url")

      { subject: subject, body: body, template_version: @spec[:version].to_s, template_key: @spec[:key] }
    end

    private

    def stringify(variables)
      variables.to_h.transform_keys(&:to_s).transform_values { |v| v.nil? ? "" : v.to_s }
    end

    def validate!(vars)
      used = @spec[:body_template].to_s.scan(TOKEN).flatten + @spec[:subject_template].to_s.scan(TOKEN).flatten
      used.uniq.each do |name|
        raise ArgumentError, "unsupported template variable=#{name}" unless @allowlist.include?(name)
        raise ArgumentError, "missing template variable=#{name}" unless vars.key?(name)
      end
      vars.each_key do |name|
        raise ArgumentError, "variable not allowlisted=#{name}" unless @allowlist.include?(name)
      end
    end

    def substitute(template, vars, html:)
      template.to_s.gsub(TOKEN) do
        value = vars[Regexp.last_match(1)]
        html ? ERB::Util.html_escape(value) : value
      end
    end

    def validate_action_url!(url)
      return if url.blank?

      uri = URI.parse(url)
      raise ArgumentError, "invalid action_url" unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
      host = uri.host.to_s.downcase
      allowed = TemplateRegistry::APPROVED_HOST_SUFFIXES.any? { |suffix| host == suffix || host.end_with?(".#{suffix}") }
      raise ArgumentError, "action_url host not approved" unless allowed
    rescue URI::InvalidURIError
      raise ArgumentError, "invalid action_url"
    end
  end
end

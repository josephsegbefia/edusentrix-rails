# frozen_string_literal: true

require "json"
require "digest"
require "fileutils"

module DesignTokens
  class Generator
    ROOT = Rails.root
    SOURCE = ROOT.join("design_tokens/tokens.json")
    CSS_OUT = ROOT.join("app/assets/stylesheets/design_tokens.generated.css")
    TS_OUT = ROOT.join("app/javascript/design_tokens.generated.ts")
    MANIFEST = ROOT.join("design_tokens/generated.manifest.json")

    def self.generate!(write: true)
      new.generate!(write: write)
    end

    def self.drift?
      new.drift?
    end

    def generate!(write: true)
      tokens = JSON.parse(SOURCE.read)
      resolved_light = resolve_theme(tokens, "light")
      resolved_dark = resolve_theme(tokens, "dark")
      primitive_flat = flatten(tokens.fetch("primitive"), "primitive")
      component_flat = resolve_map(tokens.fetch("component"), tokens)

      css = build_css(tokens, primitive_flat, resolved_light, resolved_dark, component_flat)
      ts = build_ts(tokens, primitive_flat, resolved_light, resolved_dark, component_flat)
      digest = Digest::SHA256.hexdigest(css + ts)

      if write
        CSS_OUT.write(css)
        TS_OUT.write(ts)
        MANIFEST.write(JSON.pretty_generate({
          "source" => "design_tokens/tokens.json",
          "generated_at" => Time.now.utc.iso8601,
          "digest" => digest,
          "outputs" => [
            "app/assets/stylesheets/design_tokens.generated.css",
            "app/javascript/design_tokens.generated.ts"
          ]
        }) + "\n")
      end

      { digest: digest, css: css, ts: ts }
    end

    def drift?
      return true unless CSS_OUT.exist? && TS_OUT.exist? && MANIFEST.exist?

      current = generate!(write: false)
      manifest = JSON.parse(MANIFEST.read)
      current[:digest] != manifest["digest"] ||
        Digest::SHA256.hexdigest(CSS_OUT.read + TS_OUT.read) != current[:digest]
    end

    private

    def resolve_theme(tokens, theme)
      resolve_map(tokens.fetch("semantic").fetch(theme), tokens)
    end

    def resolve_map(map, tokens)
      map.transform_values { |v| resolve_value(v, tokens) }
    end

    def resolve_value(value, tokens)
      return value unless value.is_a?(String) && value.start_with?("{") && value.end_with?("}")

      path = value[1..-2].split(".")
      node = tokens
      path.each { |part| node = node.fetch(part) }
      node.is_a?(String) ? node : node.to_s
    end

    def flatten(node, prefix)
      out = {}
      node.each do |key, value|
        path = "#{prefix}-#{kebab(key)}"
        if value.is_a?(Hash)
          out.merge!(flatten(value, path))
        else
          out[path] = value
        end
      end
      out
    end

    def kebab(value)
      value.to_s.gsub(/([a-z])([A-Z])/, '\1-\2').gsub("_", "-").downcase
    end

    def css_var(name)
      "--es-#{name.sub(/^primitive-/, '').sub(/^component-/, 'comp-')}"
    end

    def build_css(tokens, primitive_flat, light, dark, component_flat)
      lines = []
      lines << "/* GENERATED FILE — do not edit. Source: design_tokens/tokens.json */"
      lines << "/* Checkpoint: #{tokens.dig('meta', 'checkpoint')} */"
      lines << ":root {"
      primitive_flat.each do |key, value|
        lines << "  #{css_var(key)}: #{value};"
      end
      component_flat.each do |key, value|
        lines << "  #{css_var("component-#{kebab(key)}")}: #{value};"
      end
      light.each do |key, value|
        lines << "  --es-#{kebab(key)}: #{value};"
      end
      lines << "}"
      lines << ""
      lines << "html.dark {"
      dark.each do |key, value|
        lines << "  --es-#{kebab(key)}: #{value};"
      end
      lines << "}"
      lines << ""
      lines << "@media (prefers-reduced-motion: reduce) {"
      lines << "  :root {"
      lines << "    --es-motion-duration-fast: 0ms;"
      lines << "    --es-motion-duration-normal: 0ms;"
      lines << "    --es-motion-duration-slow: 0ms;"
      lines << "  }"
      lines << "}"
      lines << ""
      lines.join("\n") + "\n"
    end

    def build_ts(tokens, primitive_flat, light, dark, component_flat)
      payload = {
        meta: tokens.fetch("meta"),
        primitive: primitive_flat,
        component: component_flat,
        semantic: { light: light, dark: dark }
      }
      <<~TS
        /* GENERATED FILE — do not edit. Source: design_tokens/tokens.json */
        /* Provisional mobile/shared export until Konect/Learn repos are inspected (O-08). */
        export const edusentrixTokens = #{JSON.pretty_generate(payload)} as const;
        export type EduSentrixTokens = typeof edusentrixTokens;
        export default edusentrixTokens;
      TS
    end
  end
end

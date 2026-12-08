# frozen_string_literal: true

namespace :design_tokens do
  desc "Generate CSS and TypeScript design tokens from design_tokens/tokens.json"
  task generate: :environment do
    require Rails.root.join("lib/design_tokens/generator")
    result = DesignTokens::Generator.generate!
    puts "Generated design tokens digest=#{result[:digest]}"
    puts " - app/assets/stylesheets/design_tokens.generated.css"
    puts " - app/javascript/design_tokens.generated.ts"
  end

  desc "Fail if generated design tokens drift from design_tokens/tokens.json"
  task check: :environment do
    require Rails.root.join("lib/design_tokens/generator")
    if DesignTokens::Generator.drift?
      abort "Design token drift detected. Run: bin/rails design_tokens:generate"
    else
      puts "Design tokens OK (no drift)."
    end
  end
end

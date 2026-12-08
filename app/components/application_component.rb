# frozen_string_literal: true

class ApplicationComponent < ViewComponent::Base
  def class_names(*args)
    token_list(*args)
  end

  def token_list(*args)
    tokens = []
    args.each do |arg|
      case arg
      when Hash
        arg.each { |k, v| tokens << k if v }
      when Array
        tokens.concat(arg.compact)
      else
        tokens << arg if arg
      end
    end
    tokens.join(" ")
  end
end

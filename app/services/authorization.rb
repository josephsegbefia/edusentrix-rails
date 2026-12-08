# frozen_string_literal: true

module Authorization
  class Error < StandardError; end
  class ContextError < Error; end
  class Denied < Error; end
  class UnknownPermission < Denied; end
end

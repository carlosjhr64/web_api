# rubocop:disable Style/FrozenStringLiteralComment

# Standard Libraries
require 'net/http'
# External Gems
require 'crstruct'
# This Gem
class WebApi
  # rubocop:disable-next Style/MutableConstant
  VERSION = '2.0.261220'
  # rubocop:disable Style/RedundantFileExtensionInRequire
  require_relative 'web_api/web_api_method.rb'
  require_relative 'web_api/web_api.rb'
  # rubocop:enable Style/RedundantFileExtensionInRequire
end
# rubocop:enable Style/FrozenStringLiteralComment

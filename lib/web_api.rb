# Standard Libraries
require 'net/http'
# External Gems
require 'crstruct'
# This Gem
class WebApi
  VERSION = '2.0.261220'
  require_relative 'web_api/web_api_method.rb'
  require_relative 'web_api/web_api.rb'
end

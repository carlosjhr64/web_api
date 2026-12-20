# frozen_string_literal: true

# Standard Libraries
require 'net/http'
autoload :JSON, 'json'

# External Gems
require 'crstruct'
autoload :CSV,      'csv'
autoload :Nokogiri, 'nokogiri'

# Ruby library for web APIs.
class WebApi
  VERSION = '3.0.261220'
end

require_relative 'web_api/web_api_method'
require_relative 'web_api/web_api'

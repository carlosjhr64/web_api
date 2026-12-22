Gem::Specification.new do |s|
  ## INFO ##
  s.name     = 'web_api'
  s.version  = '3.0.261222'
  s.homepage = 'https://github.com/carlosjhr64/web_api'
  s.author   = 'CarlosJHR64'
  s.email    = 'carlosjhr64@gmail.com'
  s.date     = '2026-12-22'
  s.licenses = ['MIT']
  ## DESCRIPTION ##
  s.summary  = <<~SUMMARY
    Lightweight Ruby client for HTTP APIs. Configure a base URL and shared
    defaults once, register endpoints with `#add` (or opt into dynamic calls),
    and let `WebApi` handle request building and lazy response parsing for JSON,
    CSV, HTML, or plain text.
  SUMMARY
  s.description = <<~DESCRIPTION
    Lightweight Ruby client for HTTP APIs. Configure a base URL and shared
    defaults once, register endpoints with `#add` (or opt into dynamic calls),
    and let `WebApi` handle request building and lazy response parsing for JSON,
    CSV, HTML, or plain text.
  DESCRIPTION
  ## FILES ##
  s.require_paths = ['lib']
  s.files = %w[
    .version
    CREDITS.md
    README.md
    lib/web_api.rb
    lib/web_api/web_api.rb
    lib/web_api/web_api_method.rb
  ]
  ## REQUIREMENTS ##
  s.add_runtime_dependency 'crstruct', '~> 2.0', '>= 2.0.261220'
  s.add_runtime_dependency 'csv', '~> 3.3', '>= 3.3.8'
  s.add_runtime_dependency 'nokogiri', '~> 1.19', '>= 1.19.7'
  s.required_ruby_version = '~> 4.0', '>= 4.0.0'
end

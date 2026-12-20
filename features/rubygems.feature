Feature: RubyGems JSON API example

  Background:
    Given command "examples/rubygems"

  Scenario: Fetch gem summary
    Given option "web_api"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout includes "name:         web_api"
    And stdout includes "authors:      CarlosJHR64"
    And stdout includes "licenses:     MIT"
    And stdout includes "homepage_uri: https://github.com/carlosjhr64/web_api"

  Scenario: Fetch a single field
    Given options "--field=authors web_api"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout is 'CarlosJHR64'

  Scenario: Unknown gem returns error
    Given option "nonexistent_gem_xyz_99999"
    When we run command
    Then exit status is "1"
    And stderr includes "Not Found"

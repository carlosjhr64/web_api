Feature: wttr.in plain text example

  Background:
    Given command "examples/wttr"

  Scenario: Fetch default one-line weather
    Given option "London"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout includes "London:"
    And stdout matches /[+-]\d+°[CF]/

  Scenario: Format location only
    Given options "--format=%l London"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout is 'London'

  Scenario: Format temperature only
    Given options "--format=%t London"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout matches /^[+-]\d+°[CF]$/

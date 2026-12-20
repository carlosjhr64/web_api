Feature: IANA HTTP status codes CSV example

  Background:
    Given command "examples/http_status"

  Scenario: Look up standard status code
    Given option "200"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout is '200 OK'

  Scenario: Include RFC reference
    Given options "--ref 404"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout includes "404 Not Found"
    And stdout includes "RFC 9110"

  Scenario: Look up unassigned range
    Given option "150"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And stdout is '150 Unassigned'

  Scenario: Unknown status code returns error
    Given option "999"
    When we run command
    Then exit status is "1"
    And stderr is 'Unknown status code: 999'

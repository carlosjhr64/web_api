Feature: Wiktionary HTML example

  Background:
    Given command "examples/wiktionary"

  Scenario: Fetch word definitions
    Given option "ruby"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And header is "ruby"
    And stdout includes "1. "
    And stdout includes "corundum"
    And stdout includes "3. "

  Scenario: Limit definition count
    Given options "--limit=1 ruby"
    When we run command
    Then exit status is "0"
    And stderr is ""
    And header is "ruby"
    And stdout includes "1. "
    And stdout does not include "2. "

  Scenario: Unknown word returns error
    Given option "nonexistentwordxyz99999"
    When we run command
    Then exit status is "1"
    And stderr includes "Not Found"

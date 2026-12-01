@mani_signals
Feature: Testing mani signals task

  Background:
    * Given command "./bin/mani"

  Scenario: signals for spy
    * Given option "signals spy"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "## SPY"
    * Then stdout includes "Expected Week High:"
    * Then stdout includes "WkMMA:"

  Scenario: invalid color flag
    * Given option "signals --color=blue"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "color must be green, red, or default."

  Scenario: invalid uppercase symbol
    * Given option "signals SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani signals ##"

  Scenario: invalid flag
    * Given option "signals --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani signals ##"

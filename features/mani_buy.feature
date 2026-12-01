@mani_buy
Feature: Testing mani buy task

  Background:
    * Given command "./bin/mani"

  Scenario: missing arguments
    * Given option "buy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

  Scenario: missing amount
    * Given option "buy spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

  Scenario: invalid uppercase symbol
    * Given option "buy SPY 5"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

  Scenario: zero amount is rejected
    * Given option "buy spy 0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

  Scenario: non-numeric amount is rejected
    * Given option "buy spy abc"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

  Scenario: invalid flag
    * Given option "buy spy 5 --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani buy ##"

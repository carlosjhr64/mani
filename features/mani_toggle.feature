@mani_toggle
Feature: Testing mani toggle task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol
    * Given option "toggle"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani toggle ##"

  Scenario: invalid uppercase symbol
    * Given option "toggle AAPL"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani toggle ##"

  Scenario: too many arguments
    * Given option "toggle aapl wmt"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani toggle ##"

  Scenario: invalid flag
    * Given option "toggle aapl --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani toggle ##"

@mani_history
Feature: Testing mani history task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "history"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani history ##"

  Scenario: both symbol and all flag
    * Given option "history spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani history ##"

  Scenario: invalid uppercase symbol
    * Given option "history SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani history ##"

  Scenario: invalid flag
    * Given option "history spy --limit=1"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani history ##"

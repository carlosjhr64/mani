@mani_forecasts
Feature: Testing mani forecasts task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "forecasts"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani forecasts ##"

  Scenario: both symbol and all flag
    * Given option "forecasts spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani forecasts ##"

  Scenario: invalid uppercase symbol
    * Given option "forecasts SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani forecasts ##"

  Scenario: invalid flag
    * Given option "forecasts spy --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani forecasts ##"

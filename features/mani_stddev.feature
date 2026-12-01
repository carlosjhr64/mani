@mani_stddev
Feature: Testing mani stddev task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "stddev"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stddev ##"

  Scenario: both symbol and all flag
    * Given option "stddev spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stddev ##"

  Scenario: invalid uppercase symbol
    * Given option "stddev SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stddev ##"

  Scenario: invalid flag
    * Given option "stddev spy --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stddev ##"

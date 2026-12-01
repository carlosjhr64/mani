@mani_mma
Feature: Testing mani mma task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "mma"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani mma ##"

  Scenario: both symbol and all flag
    * Given option "mma spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani mma ##"

  Scenario: invalid uppercase symbol
    * Given option "mma SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani mma ##"

  Scenario: invalid flag
    * Given option "mma spy --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani mma ##"

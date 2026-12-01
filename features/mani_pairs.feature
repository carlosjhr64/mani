@mani_pairs
Feature: Testing mani pairs task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "pairs"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani pairs ##"

  Scenario: both symbol and all flag
    * Given option "pairs spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani pairs ##"

  Scenario: invalid uppercase symbol
    * Given option "pairs SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani pairs ##"

  Scenario: invalid flag
    * Given option "pairs spy --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani pairs ##"

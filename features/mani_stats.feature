@mani_stats
Feature: Testing mani stats task

  Background:
    * Given command "./bin/mani"

  Scenario: stats for spy
    * Given option "stats spy"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "Sharpe:"
    * Then stdout includes "Weight:"

  Scenario: missing symbol
    * Given option "stats"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stats ##"

  Scenario: invalid uppercase symbol
    * Given option "stats SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stats ##"

  Scenario: invalid flag
    * Given option "stats spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani stats ##"

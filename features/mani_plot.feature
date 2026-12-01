@mani_plot
Feature: Testing mani plot task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol
    * Given option "plot"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani plot ##"

  Scenario: invalid uppercase symbol
    * Given option "plot SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani plot ##"

  Scenario: too many symbols
    * Given option "plot spy qqq"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani plot ##"

  Scenario: invalid flag
    * Given option "plot spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani plot ##"

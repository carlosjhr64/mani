@mani_sell
Feature: Testing mani sell task

  Background:
    * Given command "./bin/mani"

  Scenario: missing arguments
    * Given option "sell"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

  Scenario: missing amount
    * Given option "sell spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

  Scenario: invalid uppercase symbol
    * Given option "sell SPY 5"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

  Scenario: zero amount is rejected
    * Given option "sell spy 0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

  Scenario: non-numeric amount is rejected
    * Given option "sell spy abc"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

  Scenario: invalid flag
    * Given option "sell spy 5 --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sell ##"

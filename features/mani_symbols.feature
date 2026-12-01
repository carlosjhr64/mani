@mani_symbols
Feature: Testing mani symbols task

  Background:
    * Given command "./bin/mani"

  Scenario: list update symbols
    * Given option "symbols"
    * When we run command
    * Then exit status is "0"
    * Then stdout includes "spy"
    * Then stderr matches /\A\d+\z/

  Scenario: list all symbols
    * Given option "symbols --all"
    * When we run command
    * Then exit status is "0"
    * Then stdout includes "spy"
    * Then stderr matches /\A\d+\z/

  Scenario: list detailed symbols
    * Given option "symbols --detailed"
    * When we run command
    * Then exit status is "0"
    * Then stdout includes "spy:"

  Scenario: clean combined with all is rejected
    * Given option "symbols --clean --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani symbols ##"

  Scenario: unexpected argument is rejected
    * Given option "symbols spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani symbols ##"

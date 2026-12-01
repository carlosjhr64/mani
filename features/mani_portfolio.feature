@mani_portfolio
Feature: Testing mani portfolio task

  Background:
    * Given command "./bin/mani"

  Scenario: portfolio report
    * Given option "portfolio"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then header is "# Portfolio"
    * Then stdout includes "Portfolio_Value:"

  Scenario: unexpected argument
    * Given option "portfolio spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani portfolio ##"

  Scenario: invalid flag
    * Given option "portfolio --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani portfolio ##"

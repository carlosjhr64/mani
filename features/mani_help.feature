@mani_help
Feature: Testing mani help task

  Background:
    * Given command "./bin/mani"

  Scenario: default help
    * Given option "help"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "## mani help ##"
    * Then stdout includes "## mani list ##"

  Scenario: help for a specific task
    * Given option "help signals"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "## mani signals ##"

  Scenario: help with unknown task
    * Given option "help nosuchtask"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "No tasks matched."

  Scenario: help with invalid flag
    * Given option "help --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani help ##"

@mani_delete
Feature: Testing mani delete task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol
    * Given option "delete"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani delete ##"

  Scenario: invalid uppercase symbol
    * Given option "delete WMT"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani delete ##"

  Scenario: too many arguments
    * Given option "delete wmt spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani delete ##"

  Scenario: invalid flag
    * Given option "delete wmt --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani delete ##"

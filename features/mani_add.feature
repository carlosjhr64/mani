@mani_add
Feature: Testing mani add task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol
    * Given option "add"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani add ##"

  Scenario: invalid uppercase symbol
    * Given option "add NVDA"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani add ##"

  Scenario: too many arguments
    * Given option "add nvda NVIDIA Corp"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani add ##"

  Scenario: invalid flag
    * Given option "add nvda --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani add ##"

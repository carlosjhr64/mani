@mani_daily
Feature: Testing mani daily task

  Background:
    * Given command "./bin/mani"

  Scenario: unexpected argument
    * Given option "daily spy"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani daily ##"

  Scenario: invalid flag
    * Given option "daily --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani daily ##"

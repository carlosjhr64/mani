@mani_list
Feature: Testing mani list task

  Background:
    * Given command "./bin/mani"

  Scenario: default list
    * Given option "list"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "mani"

  Scenario: list with name format
    * Given option "list --format=name"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "signals"

  Scenario: list with dictionary format
    * Given option "list signals --format=dictionary"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "+ signals:"

  Scenario: list with code format
    * Given option "list signals --format=code"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "mani signals"

  Scenario: list with unrecognized format
    * Given option "list --format=bogus"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "Unrecognized format"

  Scenario: list with invalid flag
    * Given option "list --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani list ##"

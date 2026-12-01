@mani_sse
Feature: Testing mani sse task

  Background:
    * Given command "./bin/mani"

  Scenario: cached dump lookup
    * Given option "sse 1"
    * When we run command
    * Then exit status is "0"
    * Then stderr is ""
    * Then stdout includes "1000983."

  Scenario: missing target and flag
    * Given option "sse"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sse ##"

  Scenario: both target and --all
    * Given option "sse 1 --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sse ##"

  Scenario: invalid argument format
    * Given option "sse not_a_ffn"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani sse ##"

  Scenario: nonexistent dump number
    * Given option "sse 99999"
    * When we run command
    * Then exit status is "66"
    * Then stderr includes "No .ffn dump #99999"

  Scenario: nonexistent ffn path
    * Given option "sse /tmp/does_not_exist_mani.ffn"
    * When we run command
    * Then exit status is "66"
    * Then stderr includes "File not found:"

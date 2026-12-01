@mani_candle
Feature: Testing mani candle task

  Background:
    * Given command "./bin/mani"

  Scenario: missing symbol and all flag
    * Given option "candle"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani candle ##"

  Scenario: both symbol and all flag
    * Given option "candle spy --all"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani candle ##"

  Scenario: invalid uppercase symbol
    * Given option "candle SPY"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani candle ##"

  Scenario: invalid flag
    * Given option "candle spy --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani candle ##"

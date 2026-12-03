@mani_training
Feature: Testing mani training task

  Background:
    * Given command "./bin/mani"

  Scenario: missing arguments
    * Given option "training"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: too few arguments
    * Given option "training 3 0.5"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: fraction below minimum 0.1
    * Given option "training 3 0.05 1.0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: fraction above 1.0
    * Given option "training 3 1.5 1.0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: zero tries
    * Given option "training 0 0.5 1.0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: zero learning rate
    * Given option "training 3 0.5 0.0"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

  Scenario: unexpected option flag
    * Given option "training 3 0.5 1.0 --force"
    * When we run command
    * Then exit status is "64"
    * Then stderr includes "## mani training ##"

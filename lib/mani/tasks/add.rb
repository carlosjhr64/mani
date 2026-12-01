# frozen_string_literal: true

# ## mani add ##
# Validates `<symbol>` with Tiingo, fetches its name, and adds it to
# `SYMBOLS.rbon` with `amount: 0` and `update?: false`.
# Usage:
#   mani add <symbol> [<name>] # add symbol to SYMBOLS.rbon
module Mani
  # This file is loaded upon an :add task request.
  class Tasks
    ADD_USAGE = [
      'Takes <symbol> (lowercase letters) and optional <name>.',
      (1..2),
      Set[]
    ].freeze

    # :reek:UtilityFunction
    def add(options)
      usage = Usage.new(options, *ADD_USAGE)
      symbol, name = usage.args
      Registry.parse_symbol(usage, symbol)
      label = Registry.new.add(symbol, name:)
      puts "Added #{symbol} (#{label})"
    end
  end
end

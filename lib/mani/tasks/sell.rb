# frozen_string_literal: true

# ## mani sell ##
# Decrements `amount:` for a symbol in `SYMBOLS.rbon`.
# Rejects shorts (negative total) and `update?: false` unless `--force`.
# Usage:
#   mani sell <symbol> <amount> [--force] # decrement symbol holding
module Mani
  # This file is loaded upon a :sell task request.
  class Tasks
    SELL_MSG = 'Takes <symbol> <amount> (positive number) and optional --force.'

    # :reek:UtilityFunction
    def sell(options)
      symbol, amount = Trade.parse(options, SELL_MSG)
      before, after = Trade.new(symbol, -amount, options).apply
      puts "#{symbol}: #{before} -> #{after}"
    end
  end
end

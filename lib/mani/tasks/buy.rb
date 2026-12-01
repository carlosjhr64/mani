# frozen_string_literal: true

# ## mani buy ##
# Increments `amount:` for a symbol in `SYMBOLS.rbon`.
# Rejects symbols with `update?: false` unless `--force` is given.
# Usage:
#   mani buy <symbol> <amount> [--force] # increment symbol holding
module Mani
  # This file is loaded upon a :buy task request.
  class Tasks
    BUY_MSG = 'Takes <symbol> <amount> (positive number) and optional --force.'

    # :reek:UtilityFunction
    def buy(options)
      symbol, amount = Trade.parse(options, BUY_MSG)
      before, after = Trade.new(symbol, amount, options).apply
      puts "#{symbol}: #{before} -> #{after}"
    end
  end
end

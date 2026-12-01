# frozen_string_literal: true

# ## mani toggle ##
# Toggles `update?:` for `<symbol>` in `SYMBOLS.rbon`.
# Raises `STOP:` if enabling would exceed the 50-symbol active limit.
# Usage:
#   mani toggle <symbol> # toggle symbol update flag
module Mani
  # This file is loaded upon a :toggle task request.
  class Tasks
    TOGGLE_USAGE = [
      'Takes <symbol> (lowercase letters).',
      1,
      Set[]
    ].freeze

    # :reek:UtilityFunction
    def toggle(options)
      usage = Usage.new(options, *TOGGLE_USAGE)
      symbol = Registry.parse_symbol(usage, usage.args.first)
      state = Registry.new.toggle(symbol)
      puts "#{symbol}: update? -> #{state}"
    end
  end
end

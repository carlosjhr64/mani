# frozen_string_literal: true

# ## mani delete ##
# Deletes a symbol from `SYMBOLS.rbon` and removes its cache directory.
# Refuses symbols with non-zero `amount:` unless `--force` is given.
# Usage:
#   mani delete <symbol> [--force] # delete symbol and its cache data
module Mani
  # This file is loaded upon a :delete task request.
  class Tasks
    DELETE_USAGE = [
      'Takes <symbol> (lowercase letters) and optional --force.',
      1,
      Set['force']
    ].freeze

    # :reek:UtilityFunction
    def delete(options)
      usage = Usage.new(options, *DELETE_USAGE)
      symbol = Registry.parse_symbol(usage, usage.args.first)
      label = Registry.new.delete(symbol, options)
      puts "Deleted #{symbol} (#{label})"
    end
  end
end

# frozen_string_literal: true

# ## mani pairs ##
# Extracts scaled [input, output] training pairs from cached history and MMA
# and appends new unique pairs to the binary pairs database.
# Usage:
#   mani pairs [<symbol>] [--all] # update training pairs database
module Mani
  # This file is loaded upon a :pairs task request.
  class Tasks
    PAIRS_USAGE = [
      'Takes either symbol (lowercase letters) or all flag.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all']
    ].freeze

    # :reek:UtilityFunction
    def pairs(options)
      usage = Usage.new(options, *PAIRS_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      Pairs.run(symbol ? [symbol] : Pairs.cached_symbols)
    end
  end

  # Streams deduplicated training pairs from cached symbols into Mani::Pairs.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Pairs
    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.run(symbols)
      stream = symbols.lazy.flat_map { Samples.for(it).map(&:to_pair) }
      added, total = Mani::Pairs.open do |store|
        [store.append(stream), store.size]
      end
      puts "Added #{added} new pair(s) (total: #{total})."
    end
  end
  Tasks.private_constant :Pairs
end

# frozen_string_literal: true

# ## mani stats ##
# Computes semi-log trend, volatility, dividend, and sizing stats for a symbol.
# Usage:
#   mani stats <symbol> [--years=INT] # show symbol stats (default 4 years)
module Mani
  # This file is loaded upon a :stats task request.
  class Tasks
    STATS_USAGE = [
      'Takes a symbol (lowercase letters) and optional --years flag.',
      1,
      /\A[a-z]+\z/,
      Set['years']
    ].freeze

    STATS_FORMAT = <<~STATS
      Sharpe:    %<sharpe>17.13f
      PPY:       %<ppy>16.12f%%
      Yield:     %<div_yield>16.12f%%
      DPS:       %<dps>17.13f
      Sigma:     %<sigma>17.13f
      R-Squares: %<r_squared>16.12f%%
      Pearson:   %<pearson>16.12f%%
      Weight:    %<weight>17.13f
    STATS

    # :reek:UtilityFunction
    def stats(options)
      symbol, = Usage.new(options, *STATS_USAGE).args
      metrics = Stats.for(symbol, years: options.years || 4)
      puts format(STATS_FORMAT, metrics.to_h)
    end
  end
end

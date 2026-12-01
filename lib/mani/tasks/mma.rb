# frozen_string_literal: true

# ## mani mma ##
# Computes modified moving averages from cached history.
# On `all` flag, updates entire cache.
# Usage:
#   mani mma [<symbol>] [--all] # compute MMA for symbol
module Mani
  # This file is loaded upon a :mma task request.
  class Tasks
    MMA_USAGE = [
      'Takes either symbol (lowercase letters) or all flag.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all']
    ].freeze

    # :reek:UtilityFunction
    def mma(options)
      usage = Usage.new(options, *MMA_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      symbol ? MMA.new(symbol).compute : MMA.compute_all
    end
  end

  # Computes and caches a symbol's modified moving averages.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::MMA
    HEADER         = 'Date,WkMMA,BiWkMMA,MoMMA,QtrMMA,HalfMMA,YearMMA'
    CRYPTO_PERIODS = [7, 14, 28, 91, 182, 365].freeze
    STOCK_PERIODS  = [5, 10, 20, 63, 126, 252].freeze

    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.compute_all
      failed = ThreadPool.new.reject(cached_symbols) do |sym|
        system('mani', 'mma', sym) # permit
      end
      return if failed.empty?

      raise "STOP: Failed mma: #{failed.join(', ')}"
    end

    def initialize(symbol)
      @symbol  = symbol
      @periods = symbol.end_with?('usd') ? CRYPTO_PERIODS : STOCK_PERIODS
      @mma     = {}
    end

    def compute
      rows = [HEADER]
      CSV.foreach(history_path, headers: true) do |row|
        rows << next_row(row)
      end
      write_cache(rows)
    end

    private

    def cache_dir    = File.join(CACHE, @symbol)
    def history_path = File.join(cache_dir, 'history.csv')
    def cache_path   = File.join(cache_dir, 'mma.csv')
    def tmp_path     = "#{cache_path}.#{$PROCESS_ID}"

    def next_row(row)
      date, *ohlc, _vol = row.fields
      avg = ohlc.sum { Math.log(it.to_f) } / 4.0
      "#{date},#{@periods.map { update_period(it, avg) }.join(',')}"
    end

    def update_period(period, avg)
      value = (avg + ((@mma[period] || avg) * (period - 1))) / period
      @mma[period] = value
      Math.exp(value).round(2)
    end

    def write_cache(rows)
      FileUtils.mkdir_p(cache_dir)
      File.write(tmp_path, "#{rows.join("\n")}\n")
      File.rename(tmp_path, cache_path)
    rescue StandardError
      FileUtils.rm_f(tmp_path)
      raise
    end
  end
  Tasks.private_constant :MMA
end

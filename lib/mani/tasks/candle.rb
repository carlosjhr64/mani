# frozen_string_literal: true

# ## mani candle ##
# Computes a forecast candlestick from cached forecasts and error stddevs.
# On `all` flag, updates entire cache.
# Usage:
#   mani candle [<symbol>] [--all] # compute forecast candle for symbol
module Mani
  # This file is loaded upon a :candle task request.
  class Tasks
    CANDLE_USAGE = [
      'Takes either symbol (lowercase letters) or all flag.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all']
    ].freeze

    # :reek:UtilityFunction
    def candle(options)
      usage = Usage.new(options, *CANDLE_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      symbol ? Candle.new(symbol).compute : Candle.compute_all
    end
  end

  # Computes and caches a symbol's 1-sigma forecast candlestick.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Candle
    HEADER = 'Open,High,Low,Close'

    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.compute_all
      failed = ThreadPool.new.reject(cached_symbols) do |sym|
        system('mani', 'candle', sym) # permit
      end
      return if failed.empty?

      raise "STOP: Failed candle: #{failed.join(', ')}"
    end

    def self.rms(values)
      Math.sqrt(values.sum { it * it } / values.size)
    end

    def self.spread(logs, upper_err, lower_err)
      avg, std = Scale.mean_std(logs)
      stdm = std / Math.sqrt(logs.size)
      low  = avg - Math.hypot(stdm, lower_err)
      high = avg + Math.hypot(stdm, upper_err)
      [Math.exp(low).round(2), Math.exp(high).round(2)]
    end

    def initialize(symbol)
      @symbol = symbol
    end

    def compute
      uhs, lhs, uls, lls = pooled_stddev
      highs, lows = read_forecast_logs
      ohlc = [[highs, uhs, lhs], [lows, uls, lls]].flat_map do |args|
        self.class.spread(*args)
      end
      write_cache([HEADER, ohlc.join(',')])
    end

    private

    def cache_dir      = File.join(CACHE, @symbol)
    def forecasts_path = File.join(cache_dir, 'forecasts.csv')
    def stddev_path    = File.join(cache_dir, 'stddev.csv')
    def cache_path     = File.join(cache_dir, 'candle.csv')
    def tmp_path       = "#{cache_path}.#{$PROCESS_ID}"

    def pooled_stddev
      rows = CSV.read(stddev_path, headers: true)
                .map { it.fields[1..4].map(&:to_f) }
      raise "DATAERR: No stddev data for '#{@symbol}'" if rows.empty?

      rows.transpose.map { self.class.rms(it) }
    end

    def read_forecast_logs
      rows = CSV.read(forecasts_path, headers: true)
                .map { it.fields.map { |val| Math.log(val.to_f) } }
      raise "DATAERR: Need >= 2 forecasts for '#{@symbol}'" if rows.size < 2

      rows.transpose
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
  Tasks.private_constant :Candle
end

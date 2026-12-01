# frozen_string_literal: true

# ## mani forecasts ##
# Runs trained neural networks on cached history/MMA to forecast weekly hi/lo.
# On `all` flag, updates entire cache.
# Usage:
#   mani forecasts [<symbol>] [--all] # generate forecasts for symbol
module Mani
  # This file is loaded upon a :forecasts task request.
  class Tasks
    FORECASTS_USAGE = [
      'Takes either symbol (lowercase letters) or all flag.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all']
    ].freeze

    # :reek:UtilityFunction
    def forecasts(options)
      usage = Usage.new(options, *FORECASTS_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      symbol ? Forecasts.new(symbol).compute : Forecasts.compute_all
    end
  end

  # Generates and caches weekly high/low forecasts for a symbol.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Forecasts
    HEADER = 'wkHigh,wkLow'

    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.compute_all
      failed = ThreadPool.new.reject(cached_symbols) do |sym|
        system('mani', 'forecasts', sym) # permit
      end
      return if failed.empty?

      raise "STOP: Failed forecasts: #{failed.join(', ')}"
    end

    def self.build_inputs(window, mma)
      _, opens, highs, lows, closes, volumes = window.transpose
      features = { dv20: volumes, dh20: highs, dl20: lows,
                   do5: opens.last(5), dc5: closes.last(5), mma: }
      reference = %i[dh20 dl20 do5 dc5].flat_map { features[it] }
      [Scale.new(features).values, reference]
    end

    def initialize(symbol)
      @symbol = symbol
    end

    def compute
      window = read_window
      mma_date, *mma = read_last_mma
      verify_dates(window.last[0], mma_date)
      inputs, reference = self.class.build_inputs(window, mma)
      write_cache(predict_all(inputs, reference).unshift(HEADER))
    end

    private

    def cache_dir    = File.join(CACHE, @symbol)
    def history_path = File.join(cache_dir, 'history.csv')
    def mma_path     = File.join(cache_dir, 'mma.csv')
    def cache_path   = File.join(cache_dir, 'forecasts.csv')
    def tmp_path     = "#{cache_path}.#{$PROCESS_ID}"

    def predict_all(inputs, reference)
      Network.load_all.map do |ffn|
        Scale.unscale(ffn * inputs, reference).map { it.round(2) }.join(',')
      end
    end

    def read_window
      rows = CSV.read(history_path, headers: true)
                .filter_map { it.fields if it['Volume'].to_i.positive? }
                .last(20)
      return rows if rows.size == 20

      raise "DATAERR: Not enough history for '#{@symbol}'"
    end

    def read_last_mma
      row = CSV.read(mma_path, headers: true)[-1]
      return row.fields if row

      raise "DATAERR: No MMA data for '#{@symbol}'"
    end

    def verify_dates(date, mma_date)
      unless Date.today - Date.parse(date) <= 4
        raise "DATAERR: Stale history date '#{date}' for '#{@symbol}'"
      end
      return if mma_date == date

      raise "DATAERR: Date mismatch '#{date}'/'#{mma_date}' for '#{@symbol}'"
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
  Tasks.private_constant :Forecasts
end

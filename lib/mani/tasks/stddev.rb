# frozen_string_literal: true

# ## mani stddev ##
# Computes directional log-error standard deviations for trained networks.
# On `all` flag, updates entire cache. Use `--limit=INT` to cap `.ffn` count.
# Usage:
#   mani stddev [<symbol>] [--all] [--limit=INTEGER] # compute forecast stddev
module Mani
  # This file is loaded upon a :stddev task request.
  class Tasks
    STDDEV_USAGE = [
      'Takes symbol (lowercase) or --all, with optional --limit.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all', 'limit']
    ].freeze

    # :reek:UtilityFunction
    def stddev(options)
      usage = Usage.new(options, *STDDEV_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      Stddev.run(symbol, limit: options.limit)
    end
  end

  # Accumulates directional squared log errors and computes sample semi-stddev.
  ErrorStats = Struct.new(:uhe, :lhe, :ule, :lle, :uhn, :lhn, :uln, :lln) do
    def self.empty = new(0.0, 0.0, 0.0, 0.0, 0, 0, 0, 0)

    def record(actual_logs, pred_logs)
      record_high(actual_logs[0] - pred_logs[0])
      record_low(actual_logs[1] - pred_logs[1])
    end

    def to_row(number)
      vals = [[uhe, uhn], [lhe, lhn], [ule, uln], [lle, lln]].map do |sum, cnt|
        cnt > 1 ? Math.sqrt(sum / (cnt - 1.0)) : 0.0
      end
      "#{number},#{vals.join(',')}"
    end

    private

    def record_high(err)
      sq = err * err
      if err.positive?
        self.uhe += sq
        self.uhn += 1
      else
        self.lhe += sq
        self.lhn += 1
      end
    end

    def record_low(err)
      sq = err * err
      if err.negative?
        self.lle += sq
        self.lln += 1
      else
        self.ule += sq
        self.uln += 1
      end
    end
  end
  private_constant :ErrorStats

  # Computes and caches forecast error standard deviations for a symbol.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Stddev
    HEADER = %w[
      Dump StdLogUpperHigh StdLogLowerHigh StdLogUpperLow StdLogLowerLow
    ].join(',')

    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.run(symbol, limit: nil)
      return new(symbol, limit:).compute if symbol

      compute_all(limit ? ["--limit=#{limit}"] : [])
    end

    def self.compute_all(flags = [])
      failed = ThreadPool.new.reject(cached_symbols) do |sym|
        system('mani', 'stddev', sym, *flags) # permit
      end
      return if failed.empty?

      raise "STOP: Failed stddev: #{failed.join(', ')}"
    end

    def self.evaluate(ffn, samples)
      samples.each_with_object(ErrorStats.empty) do |sample, stats|
        pred = (ffn * sample.input).map { sample.avg - (sample.std * it) }
        stats.record(sample.actual_logs, pred)
      end
    end

    def initialize(symbol, limit: nil)
      @symbol = symbol
      @limit  = limit
    end

    def compute
      samples = Samples.for(@symbol)
      raise "DATAERR: Not enough samples for '#{@symbol}'" if samples.empty?

      rows = Network.load_numbered(limit: @limit).map do |number, ffn|
        self.class.evaluate(ffn, samples).to_row(number)
      end
      write_cache(rows.unshift(HEADER))
    end

    private

    def cache_dir  = File.join(CACHE, @symbol)
    def cache_path = File.join(cache_dir, 'stddev.csv')
    def tmp_path   = "#{cache_path}.#{$PROCESS_ID}"

    def write_cache(rows)
      FileUtils.mkdir_p(cache_dir)
      File.write(tmp_path, "#{rows.join("\n")}\n")
      File.rename(tmp_path, cache_path)
    rescue StandardError
      FileUtils.rm_f(tmp_path)
      raise
    end
  end
  Tasks.private_constant :Stddev
end

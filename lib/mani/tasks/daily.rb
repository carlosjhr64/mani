# frozen_string_literal: true

# ## mani daily ##
# Runs the daily update pipeline for all symbols marked for update:
# cleans unmaintained caches (`symbols --clean`), then runs sequential `history`
# downloads overlapped with parallel `mma`, `forecasts`, `stddev`, and `candle`
# workers.
# Usage:
#   mani daily [--force] [--limit=INTEGER] # run daily update pipeline
module Mani
  # This file is loaded upon a :daily task request.
  class Tasks
    DAILY_USAGE = [
      'Takes no arguments; optional --force and --limit flags.',
      0,
      Set['force', 'limit']
    ].freeze

    # :reek:UtilityFunction
    def daily(options)
      Usage.new(options, *DAILY_USAGE)
      Daily.new(Daily.flags_for(options)).run
    end
  end

  # Coordinates sequential history downloads with parallel analysis workers.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Daily
    PIPELINE = %w[mma forecasts stddev candle].freeze

    def self.flags_for(options)
      limit = options.limit
      Hash.new { [] }.tap do |flags|
        flags['history'] = ['--force'] if options.force
        flags['stddev'] = ["--limit=#{limit}"] if limit
      end
    end

    def self.update_symbols
      RBON.load(File.read(Mani.symbols_path))
          .select { |_, info| info[:update?] }
          .keys
          .map(&:to_s)
    end

    def initialize(flags = Hash.new { [] })
      @flags    = flags
      @mutex    = Mutex.new
      @failures = []
    end

    def run
      clean_symbols
      symbols = self.class.update_symbols
      stream_updates(symbols)
      report(symbols.size)
    end

    private

    def stream_updates(symbols)
      ThreadPool.new.stream(method(:run_pipeline)) do |queue|
        symbols.each { queue << it if step_ok?(it, 'history') }
      end
    end

    def clean_symbols
      trace('symbols: clean')
      return if system('mani', 'symbols', '--clean') # permit

      raise 'STOP: Failed symbols --clean'
    end

    def run_pipeline(symbol)
      return unless PIPELINE.all? { step_ok?(symbol, it) }

      trace("#{symbol}: done".colorize(:green))
    end

    def step_ok?(symbol, step)
      trace("#{symbol}: #{step}")
      return true if system('mani', step, symbol, *@flags[step]) # permit

      record_failure(symbol, step)
      false
    end

    def record_failure(symbol, step)
      @mutex.synchronize do
        @failures << [symbol, step]
        warn "#{symbol}: #{step} FAILED".colorize(:red)
      end
    end

    def trace(message)
      @mutex.synchronize { warn message }
    end

    def report(total)
      return report_success(total) if @failures.empty?

      report_failures(total)
    end

    def report_failures(total)
      count = @failures.size
      lines = @failures.map { |sym, step| "  #{sym}: #{step}" }
      warn "\nDaily failures (#{count}/#{total}):\n#{lines.join("\n")}"
        .colorize(:red)
      raise "STOP: Daily failed for #{count} symbol(s)"
    end

    def report_success(total)
      warn "\nDaily complete: #{total} symbols updated.".colorize(:green)
    end
  end
  Tasks.private_constant :Daily
end

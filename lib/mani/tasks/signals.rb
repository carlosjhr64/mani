# frozen_string_literal: true

# ## mani signals ##
# Screens symbols for weekly forecast buy/sell signals, expected ranges,
# profitability, and moving averages.
# Options:
#   --color=WORD       green(buy) or red(sell)
#   --mult=DECIMAL     expand(contract) the sweet zone
#   --spread=DECIMAL   expected week profitability potential(%)
#   --sweet            stocks in the sweet zone
# Usage:
#   mani signals [<symbol>+] [:options+] # sweet stock picks
module Mani
  # This file is loaded upon a :signals task request.
  class Tasks
    SIGNALS_USAGE = [
      'Takes optional symbols (lowercase) and filter flags.',
      (0..),
      /\A[a-z]+\z/,
      Set['color', 'mult', 'spread', 'sweet']
    ].freeze
    SIGNAL_COLORS = Set['green', 'red', 'default'].freeze

    # :reek:UtilityFunction
    def signals(options)
      usage = Usage.new(options, *SIGNALS_USAGE)
      color = options.color
      if color && !SIGNAL_COLORS.include?(color)
        usage.error!('color must be green, red, or default.')
      end
      Signals.new(options).display(usage.args || [])
    end
  end

  # Holds CLI screening filter criteria.
  SignalFilters = Data.define(:mult, :color, :spread, :sweet) do
    def self.from(options)
      new(
        mult: options.mult || 1.0,
        color: options.color&.to_sym,
        spread: options.spread,
        sweet: options.sweet
      )
    end

    def matches?(entry)
      (!color || entry.signal == color) &&
        (!spread || entry.profitability >= spread / 100.0) &&
        (!sweet || entry.sweet?)
    end
  end

  # Holds log-space mean, mult*std bounds, and min/max for forecast series.
  ForecastSpread = Data.define(:avg, :low, :high, :min, :max) do
    def self.from(logs, mult)
      avg, std = Scale.mean_std(logs)
      min, max = logs.minmax
      delta = mult * std
      new(avg:, low: avg - delta, high: avg + delta, min:, max:)
    end
  end

  # Holds a symbol's cached forecast candle (dollar space).
  ForecastCandle = Data.define(:open, :high, :low, :close) do
    def self.read(path, symbol)
      row = CSV.read(path, headers: true)[0]
      raise "DATAERR: No candle data for '#{symbol}'" unless row

      new(*row.fields.map(&:to_f))
    end
  end

  # Formats currency and percentage values for signal reports.
  module SignalFormat
    module_function

    def dollars(amount)
      whole, frac = format('%<val>.2f', val: amount).split('.')
      grouped = whole.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
      "$#{grouped}.#{frac}"
    end

    def exp(log_val) = dollars(Math.exp(log_val))
    def pair(first, second) = "(#{first}, #{second})"
    def exp_pair(first, second) = pair(exp(first), exp(second))

    def range_line(label, spread, candle_pair)
      parts = [
        exp(spread.avg),
        pair(*candle_pair.map { dollars(it) }),
        exp_pair(spread.low, spread.high),
        exp_pair(spread.min, spread.max)
      ]
      "* #{label} #{parts.join(' ')}"
    end
  end

  # Holds computed weekly signal metrics for a single symbol.
  SignalEntry = Data.define(
    :symbol, :info, :last, :candle, :high_spread, :low_spread, :mma
  ) do
    def profitability = (candle.open - candle.close) / last

    def signal
      return :green if last < candle.close
      return :red   if last > candle.open

      :default
    end

    def sweet?
      log_last = Math.log(last)
      high_spread.low < log_last || low_spread.high > log_last
    end

    def format_lines
      [header_line, close_line, high_line, low_line, profit_line, "* #{mma}"]
    end

    private

    def high_line
      SignalFormat.range_line(
        'Expected Week High:', high_spread, [candle.open, candle.high]
      )
    end

    def low_line
      SignalFormat.range_line(
        'Expected Week Low: ', low_spread, [candle.low, candle.close]
      )
    end

    def profit_line
      format('* Profitability:  %<pct>.1f%%', pct: 100.0 * profitability)
    end

    def header_style
      sig = signal
      return sig unless profitability.positive? && sig != :default

      { color: sig, mode: :underline }
    end

    def header_line
      parts = [symbol.upcase, info[:name]].compact.join(' - ')
      mark  = info[:amount].to_f.positive? ? ' *' : ''
      "## #{parts}#{mark}".colorize(header_style)
    end

    def close_line
      amount = info[:amount]
      base   = "* Last Close: #{SignalFormat.dollars(last)}"
      return base unless amount.to_f.positive?

      net = SignalFormat.dollars(amount * last)
      "#{base}, Shares: #{amount}, Net: #{net}".colorize(:blue)
    end
  end
  private_constant :SignalFilters, :ForecastSpread, :ForecastCandle,
                   :SignalFormat, :SignalEntry

  # Loads cached forecast data and displays filtered signal reports.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Signals
    MMA_LABELS = %w[WkMMA BiWkMMA MoMMA QtrMMA HalfMMA YearMMA].freeze

    def initialize(options, getter: Get.new)
      @filters  = SignalFilters.from(options)
      @getter   = getter
      @registry = RBON.load(File.read(Mani.symbols_path))
    end

    def display(symbols)
      puts "* MULT: #{@filters.mult}"
      puts '* Expected format: average (candle) (mult*forecast) (minmax)'
      target_symbols(symbols).each do |sym|
        entry = load_entry(sym)
        puts entry.format_lines if @filters.matches?(entry)
      end
    end

    private

    def target_symbols(symbols)
      return symbols unless symbols.empty?

      @registry.select { |_, info| info[:update?] }.keys.map(&:to_s)
    end

    def load_entry(symbol)
      dir = File.join(CACHE, symbol)
      high_spread, low_spread = read_spreads(dir, symbol)
      SignalEntry.new(
        symbol:, info: @registry[symbol.to_sym] || {},
        last: @getter.last(symbol),
        candle: ForecastCandle.read(File.join(dir, 'candle.csv'), symbol),
        high_spread:, low_spread:,
        mma: read_mma(File.join(dir, 'mma.csv'), symbol)
      )
    end

    def read_spreads(dir, symbol)
      mult = @filters.mult
      read_forecast_logs(File.join(dir, 'forecasts.csv'), symbol)
        .map { ForecastSpread.from(it, mult) }
    end

    # :reek:UtilityFunction
    def read_forecast_logs(path, symbol)
      rows = CSV.read(path, headers: true)
                .map { it.fields.map { |val| Math.log(val.to_f) } }
      raise "DATAERR: Need >= 2 forecasts for '#{symbol}'" if rows.size < 2

      rows.transpose
    end

    # :reek:UtilityFunction
    def read_mma(path, symbol)
      row = CSV.read(path, headers: true)[-1]
      raise "DATAERR: No MMA data for '#{symbol}'" unless row

      MMA_LABELS.zip(row.fields[1..]).map { |key, val| "#{key}:#{val}" }
                .join(' ')
    end
  end
  Tasks.private_constant :Signals
end

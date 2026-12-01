# frozen_string_literal: true

module Mani
  # Computes semi-log regression risk/return stats for a cached symbol.
  class Stats
    # Holds computed metrics and latest close price for a symbol.
    Metrics = Data.define(
      :close, :sharpe, :ppy, :div_yield, :dps,
      :sigma, :r_squared, :pearson, :weight
    )
    private_constant :Metrics

    def self.for(symbol, years: 4)
      new(symbol, years:).compute
    end

    def initialize(symbol, years: 4, getter: Get.new)
      @symbol = symbol.to_s
      @years  = years
      @getter = getter
    end

    def compute
      x_vals, y_vals, close = load_series
      reg = LinearRegression.new(x_vals, y_vals)
      build_metrics(reg, close, @getter.dividend(@symbol))
    end

    private

    def load_series
      window = read_window
      raise "DATAERR: Not enough history for '#{@symbol}'" if window.size < 3

      pairs = window.map { |jd, price| [jd / 365.25, Math.log(price)] }
      [*pairs.transpose, window.last.last]
    end

    def read_window
      cutoff = Date.today.jd - (@years * 365)
      path = File.join(CACHE, @symbol, 'history.csv')
      CSV.read(path, headers: true).filter_map do |row|
        jd = Date.parse(row['Date']).jd
        [jd, row['Close'].to_f] if jd >= cutoff
      end
    end

    # :reek:FeatureEnvy
    def build_metrics(reg, close, dividend)
      sigma  = positive_sigma(reg)
      slope  = reg.slope
      sharpe = slope / sigma
      dps    = (dividend + 0.01) / (sigma * close)
      Metrics.new(
        close:, sharpe:, ppy: slope * 100.0,
        div_yield: dividend * 100.0 / close, dps:, sigma:,
        r_squared: reg.r_squared * 100.0, pearson: reg.pearson * 100.0,
        weight: [sharpe, dps].max / sigma
      )
    end

    def positive_sigma(reg)
      sigma = reg.standard_deviation
      raise "DATAERR: Zero volatility for '#{@symbol}'" if sigma.zero?

      sigma
    end
  end
end

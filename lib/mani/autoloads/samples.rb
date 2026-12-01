# frozen_string_literal: true

module Mani
  # Builds post-warmup (input, unscale stats, actual log target) samples
  # directly from cached history.csv and mma.csv without auxiliary CSV files.
  class Samples
    # Holds one date's scaled network input, unscale stats, and log targets.
    Sample = Data.define(:date, :input, :avg, :std, :actual_logs) do
      def to_pair = [input, actual_logs.map { (avg - it) / std }]
    end
    private_constant :Sample

    def self.for(symbol)
      new(symbol).build
    end

    def self.future_wkhl(rows, week)
      rows.each_cons(week + 1).to_h do |base, *future|
        _, _, highs, lows = future.transpose
        [base[0], [highs.map(&:to_f).max, lows.map(&:to_f).min]]
      end
    end

    def self.extract_features(window, mma)
      _, opens, highs, lows, closes, volumes = window.transpose
      { dv20: volumes, dh20: highs, dl20: lows,
        do5: opens.last(5), dc5: closes.last(5), mma: }
    end

    def self.build_sample(window, mma, wkhl)
      features = extract_features(window, mma)
      avg, std = Scale.mean_std(Scale.to_logs(price_ref(features)))
      Sample.new(date: window.last[0], input: Scale.new(features).values,
                 avg:, std:, actual_logs: wkhl.map { Math.log(it) })
    end

    def self.price_ref(features)
      %i[dh20 dl20 do5 dc5].flat_map { features[it] }
    end

    def initialize(symbol)
      @symbol = symbol.to_s
      @week   = @symbol.end_with?('usd') ? 7 : 5
    end

    def build
      rows = read_csv('history.csv')
      wkhl = Samples.future_wkhl(rows, @week)
      mma  = read_mma
      collect_samples(paired_windows(rows, mma, wkhl), mma, wkhl)
    end

    private

    def read_csv(name)
      CSV.read(File.join(CACHE, @symbol, name), headers: true).map(&:fields)
    end

    def read_mma
      read_csv('mma.csv').to_h { |date, *vals| [date, vals] }
    end

    # :reek:UtilityFunction
    def paired_windows(rows, mma, wkhl)
      rows.select { it[5].to_i.positive? }.each_cons(20).select do |win|
        date = win.last[0]
        mma.key?(date) && wkhl.key?(date)
      end
    end

    # :reek:UtilityFunction
    def collect_samples(paired, mma, wkhl)
      return [] if paired.empty?

      warmup = (Date.parse(paired.first.last[0]) + 365).to_s
      paired.filter_map do |win|
        date = win.last[0]
        Samples.build_sample(win, mma[date], wkhl[date]) unless date < warmup
      end
    end
  end
end

# frozen_string_literal: true

module Mani
  # Log-standardizes OHLCV windows, MMA values, and optional targets
  # for neural network input and training pairs.
  class Scale
    LIMITS = {
      dv20: 20, dh20: 20, dl20: 20, do5: 5, dc5: 5, mma: 6
    }.freeze
    private_constant :LIMITS

    def self.log_zscore(values, reference = values)
      logs = to_logs(values)
      avg, std = mean_std(to_logs(reference))
      std.zero? ? Array.new(logs.size, 0.0) : logs.map { (avg - it) / std }
    end

    def self.unscale(scaled, reference)
      avg, std = mean_std(to_logs(reference))
      scaled.map { Math.exp(avg - (std * it.to_f)) }
    end

    def self.to_logs(values)
      values.map do |val|
        num = Float(val)
        unless num.finite? && num.positive?
          raise ArgumentError, "non-positive value: #{val}"
        end

        Math.log(num)
      end
    end

    def self.mean_std(logs)
      avg = logs.sum / logs.size
      devs = logs.map { avg - it }
      [avg, Math.sqrt(devs.sum { it * it } / (devs.size - 1))]
    end

    def initialize(features, wkhl: nil)
      validate(features, wkhl)
      @features = features
      @wkhl     = wkhl
    end

    def values
      vol = Scale.log_zscore(@features[:dv20])
      stats = %i[dh20 dl20 do5 dc5].flat_map { @features[it] }
      series = stats + @features[:mma] + Array(@wkhl)
      vol + Scale.log_zscore(series, stats)
    end

    private

    # :reek:UtilityFunction
    def validate(features, wkhl)
      LIMITS.each do |key, size|
        actual = Array(features[key]).size
        raise ArgumentError, "#{key}: not length #{size}" unless actual == size
      end
      return unless wkhl && wkhl.size != 2

      raise ArgumentError, 'wkhl: not length 2'
    end
  end
end

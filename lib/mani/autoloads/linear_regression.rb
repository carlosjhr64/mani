# frozen_string_literal: true

module Mani
  # Ordinary least-squares simple linear regression using centered sums
  # for numerical stability.
  class LinearRegression
    # Holds centered summary statistics for OLS regression.
    Stats = Data.define(:slope, :intercept, :sxx, :syy, :sxy) do
      def self.from(x_values, y_values)
        mean_x, x_dev = center(x_values)
        mean_y, y_dev = center(y_values)
        sxx, syy, sxy = sums(x_dev, y_dev)
        slope = sxy / sxx
        new(slope:, intercept: mean_y - (slope * mean_x), sxx:, syy:, sxy:)
      end

      def self.sums(x_dev, y_dev)
        [dot(x_dev, x_dev), dot(y_dev, y_dev), dot(x_dev, y_dev)]
      end

      def self.center(values)
        mean = values.sum / values.size
        [mean, values.map { it - mean }]
      end

      def self.dot(left, right)
        left.zip(right).sum { |lhs, rhs| lhs * rhs }
      end

      def self.finite_float(value)
        float = Float(value)
        raise ArgumentError, 'non-finite value' unless float.finite?

        float
      end
    end
    private_constant :Stats

    attr_reader :x_values, :y_values

    def initialize(x_values, y_values)
      size = x_values.size
      raise ArgumentError, 'pair mismatch' unless size == y_values.size
      raise ArgumentError, 'need at least 2 points' if size < 2

      @x_values, @y_values = [x_values, y_values].map do |values|
        values.map { Stats.finite_float(it) }.freeze
      end
      @stats = Stats.from(@x_values, @y_values)
      raise ArgumentError, 'zero x variance' if @stats.sxx.zero?
    end

    def count = @x_values.size

    def slope = @stats.slope

    def intercept = @stats.intercept

    def predict(value) = (Stats.finite_float(value) * slope) + intercept

    # Sum of squared errors (residuals).
    def sse
      @x_values.zip(@y_values).sum do |x_val, y_val|
        (predict(x_val) - y_val)**2
      end
    end

    # Sum of squared total deviations.
    def sst = @stats.syy

    # Sum of squared regression deviations.
    def ssr = (@stats.sxy**2) / @stats.sxx

    # Pearson correlation (0.0 when y is constant).
    def pearson
      syy = @stats.syy
      return 0.0 if syy.zero?

      @stats.sxy / Math.sqrt(@stats.sxx * syy)
    end

    # Coefficient of determination (0.0 when y is constant).
    def r_squared = pearson**2

    # Residual variance with n - 2 degrees of freedom.
    def variance
      raise ArgumentError, 'need at least 3 points for variance' if count < 3

      sse / (count - 2.0)
    end

    # Residual standard deviation.
    def standard_deviation = Math.sqrt(variance)
  end
end

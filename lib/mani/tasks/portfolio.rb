# frozen_string_literal: true

# ## mani portfolio ##
# Reports portfolio valuation, trend stats, and allocation balance.
# Usage:
#   mani portfolio [--years=INT] # show portfolio report (default 4 years)
module Mani
  # This file is loaded upon a :portfolio task request.
  class Tasks
    PORTFOLIO_USAGE = [
      'Takes no arguments; optional --years flag.',
      0,
      Set['years']
    ].freeze

    # :reek:UtilityFunction
    def portfolio(options)
      Usage.new(options, *PORTFOLIO_USAGE)
      Portfolio.new(options.years || 4).display
    end
  end

  # Holds mean and +/- 1 std dev interval for portfolio color banding.
  PortfolioBand = Data.define(:mean, :low, :high, :size) do
    def self.from(values)
      count = values.size.to_f
      mean  = values.sum / count
      std   = Math.sqrt(
        values.reduce(0.0) { |acc, val| acc + ((val - mean)**2) } / count
      )
      new(mean:, low: mean - std, high: mean + std, size: count.to_i)
    end

    def color(val)
      return val > high ? :red : :magenta if val > mean

      val < low ? :green : :cyan
    end

    def shift_to_mean(val)
      (mean - val) * size / (size - 1).to_f
    end
  end
  private_constant :PortfolioBand

  # Computes and displays the color-coded portfolio report.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Portfolio
    SUMMARY_LINE = <<~SUMMARY
      # Portfolio
          Portfolio_Value: %<total>s
          Average_Value: %<avg_v>s   Std_Value_Interval: (%<low_v>s, %<high_v>s)
          Average_Pack: %<avg_p>.2f   Std_Pack_Interval: (%<low_p>.2f, %<high_p>.2f)
    SUMMARY
    STATS_LINE = '    Sharpe: %<sharpe>.4f  PPY: %<ppy>.3f%%  ' \
                 'Yield: %<div_yield>.3f%%  Sigma: %<sigma>.4f  ' \
                 'R-Squares: %<r_squared>.3f%%  Pearson: %<pearson>.3f%%  ' \
                 'Weight: %<weight>.4f'

    # Holds a single portfolio position's computed metrics and sizing.
    Entry = Data.define(:symbol, :name, :amount, :metrics, :value, :pack) do
      def self.from(symbol, info, years)
        amount  = info[:amount]
        metrics = Stats.for(symbol, years:)
        value   = amount * metrics.close
        new(symbol:, name: info[:name], amount:, metrics:, value:,
            pack: Math.log(value / metrics.weight))
      end

      def self.dollars(amount)
        whole, frac = format('%<val>.2f', val: amount).split('.')
        grouped = whole.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
        "$#{grouped}.#{frac}"
      end

      def self.header_color(val_color, pack_color)
        return val_color if val_color == pack_color

        pair = Set[val_color, pack_color]
        return :cyan    if pair == Set[:green, :cyan]
        return :magenta if pair == Set[:red, :magenta]

        :default
      end

      def format_lines(val_band, pack_band)
        vcolor = val_band.color(Math.log(value))
        pcolor = pack_band.color(pack)
        hcolor = Entry.header_color(vcolor, pcolor)
        est    = target_amount(hcolor, val_band, pack_band)
        [header_line(hcolor), format(STATS_LINE, metrics.to_h),
         value_line(vcolor, pcolor, est)]
      end

      def header_line(hcolor)
        "## #{[symbol.upcase, name].compact.join(' - ')}".colorize(hcolor)
      end

      def target_amount(hcolor, val_band, pack_band)
        return if hcolor == :default || val_band.size < 2

        shifts = [val_band.shift_to_mean(Math.log(value)),
                  pack_band.shift_to_mean(pack)]
        adjust_amount(hcolor, shifts)
      end

      def adjust_amount(hcolor, shifts)
        if %i[red magenta].include?(hcolor)
          return (amount * Math.exp(shifts.max)).floor
        end

        (amount * Math.exp(shifts.min)).floor + 1
      end

      def value_line(vcolor, pcolor, est)
        val_str  = "Value: #{Entry.dollars(value)}\t".colorize(vcolor)
        pack_str = format('Pack: %<pack>.2f', pack:).colorize(pcolor)
        amt_str  = est ? "#{amount}(#{est})" : amount
        "    Close: #{Entry.dollars(metrics.close)}\t" \
          "Amount: #{amt_str}\t#{val_str}#{pack_str}"
      end
    end
    private_constant :SUMMARY_LINE, :STATS_LINE, :Entry

    def self.load_entries(years)
      RBON.load(File.read(Mani.symbols_path)).filter_map do |symbol, info|
        next unless info[:update?] && info[:amount].positive?

        Entry.from(symbol, info, years)
      end
    end

    def initialize(years)
      @entries = self.class.load_entries(years).sort_by(&:value).reverse
      raise 'STOP: No portfolio holdings found.' if @entries.empty?

      @val_band  = PortfolioBand.from(@entries.map { Math.log(it.value) })
      @pack_band = PortfolioBand.from(@entries.map(&:pack))
    end

    def display
      puts format(SUMMARY_LINE, summary_fields)
      @entries.each { puts it.format_lines(@val_band, @pack_band) }
    end

    private

    def summary_fields
      {
        total: Entry.dollars(@entries.sum(&:value)),
        avg_v: Entry.dollars(Math.exp(@val_band.mean)),
        low_v: Entry.dollars(Math.exp(@val_band.low)),
        high_v: Entry.dollars(Math.exp(@val_band.high)),
        avg_p: @pack_band.mean, low_p: @pack_band.low, high_p: @pack_band.high
      }
    end
  end
  Tasks.private_constant :Portfolio
end

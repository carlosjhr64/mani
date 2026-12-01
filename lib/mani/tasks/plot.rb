# frozen_string_literal: true

# wile: os `gnuplot` permit

# ## mani plot ##
# Plots price financebars, MMA curves, spot price, forecasts, and dividends.
# Options: --ticks=INT, --spot=DEC, --levels=DECS, --precision=DEC,
#          --dividend=DEC, --png
# Usage:
#   mani plot <symbol> [:options+] # plot symbol chart
module Mani
  # This file is loaded upon a :plot task request.
  class Tasks
    PLOT_USAGE = [
      'Takes a symbol (lowercase letters) and optional plot flags.',
      1,
      /\A[a-z]+\z/,
      Set['dividend', 'precision', 'levels', 'spot', 'ticks', 'png']
    ].freeze

    # :reek:UtilityFunction
    def plot(options)
      symbol, = Usage.new(options, *PLOT_USAGE).args
      Plot.new(symbol, options).render
    end
  end

  # Holds sliced price series, optional overlays, spot value, and y bounds.
  PlotSeries = Data.define(
    :bars, :mma, :divs, :scatter, :candle, :spot, :bounds
  ) do
    def self.load_extras(dir, start_date, mult)
      divs = load_dividends(dir, start_date, mult)
      { divs:, scatter: load_scatter(dir), candle: load_candle(dir) }
    end

    def self.load_dividends(dir, start_date, mult)
      return [] unless mult&.positive?

      rows = CSV.read(File.join(dir, 'dividends.csv'), headers: true)
      adjust_dividends(rows, mult).select { it.first >= start_date }
    end

    def self.adjust_dividends(rows, mult)
      factor = 1.0
      rows.reverse_each.filter_map do |row|
        div = Float(row['Dividend']) / factor
        factor *= Float(row['Split'])
        [row['Date'], (div * mult).round(2)] if div.positive?
      end
    end

    def self.load_scatter(dir)
      path = File.join(dir, 'forecasts.csv')
      return [] unless File.file?(path)

      date = Date.today + 1
      CSV.read(path, headers: true).flat_map(&:fields).map { [date, it.to_f] }
    end

    def self.load_candle(dir)
      path = File.join(dir, 'candle.csv')
      return [] unless File.file?(path)

      row = CSV.read(path, headers: true)[-1]
      row ? [[Date.today + 2, *row.fields.map(&:to_f)]] : []
    end

    def self.extras(extras, spot)
      extras[:divs].map(&:last) + extras[:scatter].map(&:last) +
        extras[:candle].flat_map { it[1..] } + [spot]
    end

    def self.price_bounds(bars, mma, extras)
      values = bars.flat_map { it[1..4].map(&:to_f) } +
               mma.flat_map { it[1..].map(&:to_f) } + extras
      values.minmax.map { it.round(2) }
    end

    def min = bounds.first
    def max = bounds.last

    def tic_candidates(levels)
      latest = mma.last[1..].map { it.to_f.round(2) }
      [*levels, min, max, *latest.reverse, *candle.flat_map { it[1..] }, spot]
    end

    def data_blocks
      {
        bars:, mma:, spot: [[Date.today, spot]], divs:, scatter:, candle:
      }.reject { |_, rows| rows.empty? }
    end
  end
  private_constant :PlotSeries

  # Builds and renders a gnuplot price chart for a cached symbol.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Plot
    FINANCE  = '1:2:4:3:5 notitle with financebars'
    LINES    = '1:5 notitle with lines'
    OVERLAYS = {
      divs: '$divs using 1:2 notitle with points',
      scatter: '$scatter using 1:2 notitle with points pt "." lc rgb "black"',
      candle: '$candle using 1:2:3:4:5 notitle with candlesticks'
    }.freeze
    private_constant :FINANCE, :LINES, :OVERLAYS

    def initialize(symbol, options)
      @symbol  = symbol
      @options = options
      @series  = load_series
    end

    def render
      script = [script_header, script_data, script_plot].join("\n")
      modules = { 'GTK_MODULES' => '' }
      IO.popen(modules, %w[gnuplot --slow], 'w') do |gp| # permit
        gp.puts script
      end
    end

    private

    def ticks
      @options.ticks || (@symbol.end_with?('usd') ? 28 : 20)
    end

    def precision = (@options.precision || 2) / 100.0
    def levels    = @options.levels || []

    def load_series
      bars = read_tail('history.csv')
      mma  = read_tail('mma.csv')
      extras = PlotSeries.load_extras(
        File.join(CACHE, @symbol), bars.first.first, @options.dividend
      )
      spot = @options.spot || Get.new.last(@symbol)
      PlotSeries.new(
        bars:, mma:, spot:, **extras,
        bounds: PlotSeries.price_bounds(bars, mma, extra_prices(extras, spot))
      )
    end

    def extra_prices(extras, spot) = PlotSeries.extras(extras, spot) + levels

    def read_tail(filename)
      path = File.join(CACHE, @symbol, filename)
      rows = CSV.read(path, headers: true).to_a[1..].last(ticks)
      return rows unless rows.empty?

      raise "DATAERR: No rows in #{path}"
    end

    def ytics
      filter_ytics(@series.tic_candidates(levels))
        .sort.map { format('"$%<v>.2f" %<v>.2f', v: it) }.join(', ')
    end

    def filter_ytics(candidates)
      explicit = levels
      prec = precision
      candidates.each_with_object([]) do |val, chosen|
        chosen << val if explicit.include?(val) ||
                         chosen.none? { (val - it).abs / val < prec }
      end
    end

    def y_range
      min = @series.min
      low = [min - 1, min * 0.95].max.round(2)
      "[#{low}:#{(@series.max + 1).round(2)}]"
    end

    def terminal
      return 'png' if @options.png

      %(qt persist size 500,500 title "mani: #{@symbol}")
    end

    def script_header
      <<~GNUPLOT
        set term #{terminal}
        unset key; set title "#{@symbol}"
        set xdata time; set timefmt "%Y-%m-%d"
        set xrange ["#{@series.bars.first.first}":"#{Date.today + 4}"]
        set logscale y; set errorbars 3
        set yrange #{y_range}
        set ytics (#{ytics})
      GNUPLOT
    end

    def script_data
      @series.data_blocks.map do |name, rows|
        "$#{name} << EOD\n#{rows.map { it.join(' ') }.join("\n")}\nEOD"
      end.join("\n")
    end

    def script_plot
      lines = [
        "$bars using #{ticks < 131 ? FINANCE : LINES}",
        *(2..7).map { "$mma using 1:#{it} notitle with lines" },
        '$spot using 1:2 notitle with points pt "o"',
        *OVERLAYS.slice(*@series.data_blocks.keys).values
      ]
      "plot #{lines.join(", \\\n     ")}"
    end
  end
  Tasks.private_constant :Plot
end

# frozen_string_literal: true

CSV && JSON # autoloads

# Mani namespace.
module Mani
  # Parses and validates Tiingo EOD and crypto API responses into CSV rows.
  class TiingoParser
    DOHLCV = 'Date,Open,High,Low,Close,Volume'
    DIV_HEADER = 'Date,Dividend,Split'

    def self.parse_ohlc(raw_prices)
      raw_prices.map do |val|
        num = Float(val)
        raise ArgumentError unless num.finite? && (num = num.round(2)).positive?

        num
      end.join(',')
    end

    def self.sum_dividends(rows, cutoff)
      rows.select { it['Date'] > cutoff }.reverse_each
          .reduce([0.0, 1.0]) do |(total, factor), row|
            [total + (Float(row['Dividend']) / factor),
             factor * Float(row['Split'])]
          end.first
    end

    def self.meta_name(response)
      case (entry = response.is_a?(Array) ? response.first : response)
      when Hash then entry['name'].to_s.strip
      else ''
      end
    end

    def initialize(ticker)
      @ticker = ticker
    end

    def parse_crypto(response)
      entries = extract_crypto(response)
      [entries.map { format_crypto(it) }.unshift(DOHLCV), [DIV_HEADER]]
    end

    def parse_meta(response)
      name = TiingoParser.meta_name(response)
      return name unless name.empty?

      raise "DATAERR: #{meta_error(response)}"
    end

    def parse_eod(rows)
      validate_eod_rows(rows)
      data = rows.drop(1)
      [
        data.map { format_eod(it) }.unshift(DOHLCV),
        data.filter_map { format_dividend(it) }.unshift(DIV_HEADER)
      ]
    end

    private

    def extract_crypto(response)
      entries = response.is_a?(Array) ? response.dig(0, 'priceData') : nil
      return entries unless Array(entries).empty?

      raise "DATAERR: #{crypto_error(response)}"
    end

    def meta_error(response)
      detail = case response
               when Hash then response['detail']
               end
      detail || "Unknown ticker '#{@ticker}'"
    end

    def crypto_error(response)
      detail = case response
               when Hash then response['detail']
               end
      detail || "No history data for '#{@ticker}'"
    end

    def format_crypto(entry)
      date, *prices, volume = entry.values_at(
        'date', 'open', 'high', 'low', 'close', 'volume'
      )
      vol = Float(volume)
      raise ArgumentError if !vol.finite? || vol.negative?

      "#{Date.parse(date)},#{TiingoParser.parse_ohlc(prices)},#{vol.round}"
    rescue ArgumentError, TypeError
      raise "DATAERR: Malformed entry for '#{@ticker}': #{entry.inspect}"
    end

    def validate_eod_rows(rows)
      header = rows.is_a?(Array) ? rows.first : nil
      unless header.is_a?(Array) && header.first == 'date'
        raise "DATAERR: #{eod_error(rows)}"
      end
      raise "DATAERR: No history data for '#{@ticker}'" if rows.size < 2
    end

    def eod_error(rows)
      detail = Array(rows).flatten.join(' ').strip
      detail.empty? ? "Invalid response for '#{@ticker}'" : detail
    end

    def format_eod(row)
      date, *prices, volume = row[0, 6]
      vol = Float(volume)
      unless row.size == 8 && /\A\d{4}-\d{2}-\d{2}\z/.match?(date) &&
             vol.finite? && !vol.negative?
        raise ArgumentError
      end

      "#{date},#{TiingoParser.parse_ohlc(prices)},#{vol.to_i}"
    rescue ArgumentError, TypeError
      raise "DATAERR: Malformed row for '#{@ticker}': #{row.inspect}"
    end

    def format_dividend(row)
      div, split = row.values_at(6, 7).map { Float(it) }
      raise ArgumentError if div.negative? || !split.positive?

      "#{row[0]},#{div},#{split}" if div.positive? ||
                                     (split - 1.0).abs > Float::EPSILON
    rescue ArgumentError, TypeError
      raise "DATAERR: Malformed dividend for '#{@ticker}': #{row.inspect}"
    end
  end
  private_constant :TiingoParser

  # Fetches normalized OHLCV price history from an external market data source.
  # Currently backed by Tiingo; swap the private fetch/parser methods (or inject
  # a different client) to change providers without affecting callers.
  class Get
    DEFAULT_YEARS = 5
    TOKEN_PATH = File.join(CACHE, '.TOKEN')
    SOURCE = 'https://api.tiingo.com/tiingo/'
    EOD_COLUMNS = %w[
      date adjOpen adjHigh adjLow adjClose adjVolume divCash splitFactor
    ].join(',')
    private_constant :SOURCE, :EOD_COLUMNS

    def initialize(token: nil, years: DEFAULT_YEARS, api: nil)
      @token = token
      @years = years
      @api = api
      @today = Date.today
    end

    def history(symbol, start_date: @today.prev_year(@years),
                end_date: @today - 1)
      ticker = symbol.to_s.downcase
      dates = { startDate: start_date&.to_s, endDate: end_date&.to_s }.compact
      method = ticker.end_with?('usd') ? :fetch_crypto : :fetch_eod
      send(method, ticker, dates)
    end

    def meta(symbol)
      ticker = symbol.to_s.downcase
      response = if ticker.end_with?('usd')
                   api.crypto('', data: { tickers: ticker })
                 else
                   api.daily("/#{ticker}")
                 end
      TiingoParser.new(ticker).parse_meta(response)
    end

    # :reek:UtilityFunction
    def last(symbol)
      path = File.join(CACHE, symbol.to_s.downcase, 'history.csv')
      row = CSV.read(path, headers: true)[-1]
      Float(row&.[]('Close'))
    rescue ArgumentError, TypeError
      raise "DATAERR: Missing close price for '#{symbol}'"
    end

    # Trailing 365-day split-adjusted cash dividends per share from cache.
    def dividend(symbol)
      path = File.join(CACHE, symbol.to_s.downcase, 'dividends.csv')
      rows = CSV.read(path, headers: true)
      TiingoParser.sum_dividends(rows, (@today - 365).to_s)
    rescue ArgumentError, TypeError
      raise "DATAERR: Invalid dividend data for '#{symbol}'"
    end

    private

    def api
      @api ||= build_api
    end

    def build_api
      hdrs = { 'Content-Type': 'application/json',
               Authorization: "token #{token}" }
      WebApi.new(SOURCE, type: :get, header: hdrs).tap do |client|
        %i[daily crypto].each { client.add(it) }
      end
    end

    def token
      @token ||= ENV.fetch('TIINGO_TOKEN') { File.read(TOKEN_PATH).strip }
    end

    def fetch_crypto(ticker, dates)
      params = dates.merge(tickers: ticker, resampleFreq: '1day')
      TiingoParser.new(ticker).parse_crypto(api.crypto('/prices', data: params))
    end

    def fetch_eod(ticker, dates)
      params = dates.merge(format: 'csv', columns: EOD_COLUMNS)
      rows = api.daily("/#{ticker}/prices", data: params)
      TiingoParser.new(ticker).parse_eod(rows)
    end
  end
end

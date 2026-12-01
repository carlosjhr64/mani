# frozen_string_literal: true

module Mani
  # Updates symbol `amount:` holdings in `SYMBOLS.rbon` for `buy` and `sell`.
  class Trade
    SYMBOL = /\A[a-z]+\z/
    AMOUNT = /\A\d+(\.\d+)?\z/

    def self.parse(options, message)
      usage = Usage.new(options, message, 2, Set['force'])
      symbol, raw = usage.args
      usage.error! unless valid_args?(symbol, raw)
      [symbol, Rational(raw)]
    end

    def self.valid_args?(symbol, raw)
      SYMBOL.match?(symbol) && AMOUNT.match?(raw) && Rational(raw).positive?
    end

    def self.format_amount(rational)
      rational.denominator == 1 ? rational.to_i : rational.to_f
    end

    def initialize(symbol, delta, options, path: Mani.symbols_path)
      @symbol = symbol
      @delta  = delta
      @force  = options.force
      @path   = path
    end

    def apply
      data   = RBON.load(File.read(@path))
      result = update_entry(data)
      save(data)
      result
    end

    private

    def fetch_entry(data)
      entry = data[@symbol.to_sym]
      raise "NOINPUT: Unknown symbol '#{@symbol}'" unless entry
      return entry if entry[:update?] || @force

      raise "STOP: '#{@symbol}' has update?: false (use --force to override)"
    end

    def update_entry(data)
      entry  = fetch_entry(data)
      before = entry[:amount]
      after  = compute_amount(before)
      entry[:amount] = after
      [before, after]
    end

    def compute_amount(before)
      total = Rational(before.to_s) + @delta
      after = self.class.format_amount(total)
      raise "DATAERR: Negative amount for '#{@symbol}' (#{after})" if
        total.negative?

      after
    end

    def save(data)
      tmp = "#{@path}.#{$PROCESS_ID}"
      File.write(tmp, RBON.dump(data))
      File.rename(tmp, @path)
    end
  end
end

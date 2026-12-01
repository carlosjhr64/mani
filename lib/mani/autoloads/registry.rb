# frozen_string_literal: true

module Mani
  # Manages adding and deleting symbol entries in `SYMBOLS.rbon`.
  class Registry
    SYMBOL     = /\A[a-z]+\z/
    MAX_ACTIVE = 50

    def self.parse_symbol(usage, symbol)
      usage.error! unless SYMBOL.match?(symbol)
      symbol
    end

    def initialize(path: Mani.symbols_path, cache: CACHE, getter: nil)
      @path   = path
      @cache  = cache
      @getter = getter
      @data   = RBON.load(File.read(@path))
    end

    def add(symbol, name: nil)
      key = symbol.to_sym
      raise "STOP: Symbol '#{symbol}' already exists" if @data.key?(key)

      fetched = (@getter || Get.new).meta(symbol)
      store_entry(key, [name, fetched].compact.first)
    end

    def delete(symbol, options)
      entry = fetch_deletable(symbol, options)
      @data.delete(symbol.to_sym)
      save(@data)
      FileUtils.rm_rf(File.join(@cache, symbol))
      entry[:name]
    end

    def toggle(symbol, limit: MAX_ACTIVE)
      entry = fetch_entry(symbol)
      state = !entry[:update?]
      check_active_limit(limit) if state
      save_toggle(entry, state)
    end

    private

    def save_toggle(entry, state)
      entry[:update?] = state
      save(@data)
      state
    end

    def active_count = @data.each_value.count { it[:update?] }

    def check_active_limit(limit)
      return if active_count < limit

      raise "STOP: Would exceed list limit of #{limit} symbols"
    end

    def fetch_entry(symbol)
      @data[symbol.to_sym] || raise("STOP: Unknown symbol '#{symbol}'")
    end

    def store_entry(key, label)
      @data[key] = { amount: 0, name: label, update?: false }
      save(@data.sort.to_h)
      label
    end

    def fetch_deletable(symbol, options)
      entry  = fetch_entry(symbol)
      amount = entry[:amount]
      return entry if amount.zero? || options.force

      raise "STOP: '#{symbol}' has amount #{amount} (use --force to override)"
    end

    def save(data)
      tmp = "#{@path}.#{$PROCESS_ID}"
      File.write(tmp, RBON.dump(data))
      File.rename(tmp, @path)
    end
  end
end

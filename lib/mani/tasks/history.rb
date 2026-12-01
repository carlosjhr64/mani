# frozen_string_literal: true

# ## mani history ##
# On `all` flag, updates entire cache.
# Skips symbols whose history.csv and dividends.csv were already updated today
# unless `--force` is given.
# Usage:
#   mani history [<symbol>] [--all] [--force] # download history for symbol
module Mani
  # This file is loaded upon a :history task request.
  class Tasks
    HISTORY_USAGE = [
      'Takes either symbol (lowercase letters) or all flag.',
      (0..1),
      /\A[a-z]+\z/,
      Set['all', 'force']
    ].freeze

    # :reek:UtilityFunction
    def history(options)
      usage = Usage.new(options, *HISTORY_USAGE)
      symbol, = usage.args
      usage.error! if !symbol == !options.all

      History.run(symbol, force: options.force)
    end
  end

  # Downloads and caches a symbol's price history.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::History
    CACHE_FILES = %w[history.csv dividends.csv].freeze

    # :reek:BooleanParameter
    def self.run(symbol, force: false)
      return new(symbol, force:).download if symbol

      download_all(force ? ['--force'] : [])
    end

    def self.cached_symbols
      Dir.glob(File.join(CACHE, '*/'))
         .map { File.basename(it) }
         .grep(/\A[a-z]+\z/)
         .sort
    end

    def self.download_all(flags = [])
      failed = cached_symbols.reject do |symbol|
        system('mani', 'history', symbol, *flags) # permit
      end
      return if failed.empty?

      raise "STOP: Failed downloads: #{failed.join(', ')}"
    end

    # :reek:BooleanParameter
    def initialize(symbol, force: false, getter: Get.new)
      @symbol = symbol
      @force  = force
      @getter = getter
    end

    def download
      return if !@force && fresh?

      history_rows, dividend_rows = @getter.history(@symbol)
      FileUtils.mkdir_p(cache_dir)
      write_cache(File.join(cache_dir, 'history.csv'), history_rows)
      write_cache(File.join(cache_dir, 'dividends.csv'), dividend_rows)
    end

    private

    def cache_dir = File.join(CACHE, @symbol)

    def fresh?
      today = Date.today
      CACHE_FILES.all? do |name|
        path = File.join(cache_dir, name)
        File.file?(path) && File.mtime(path).to_date == today
      end
    end

    # :reek:UtilityFunction
    def write_cache(path, rows)
      tmp = "#{path}.#{$PROCESS_ID}"
      File.write(tmp, "#{rows.join("\n")}\n")
      File.rename(tmp, path)
    rescue StandardError
      FileUtils.rm_f(tmp)
      raise
    end
  end
  Tasks.private_constant :History
end

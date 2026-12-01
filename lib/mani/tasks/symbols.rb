# frozen_string_literal: true

# ## mani symbols ##
# Outputs symbols marked for update (or all with `--all`), with count on stderr.
# On `--clean`, syncs `~/.cache/mani/<symbol>/` directories to `:update?`.
# Usage:
#   mani symbols [--all] [--detailed] [--clean] # list or clean symbols
module Mani
  # This file is loaded upon a :symbols task request.
  class Tasks
    SYMBOLS_USAGE = [
      'Takes no arguments; [--all] [--detailed] or --clean alone.',
      0,
      Set['all', 'clean', 'detailed']
    ].freeze

    # :reek:UtilityFunction
    def symbols(options)
      usage = Usage.new(options, *SYMBOLS_USAGE)
      usage.error! if options.clean && (options.all || options.detailed)

      Symbols.new(options).run
    end
  end

  # Lists symbols from the curated RBON registry and syncs cache directories.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Symbols
    def self.sync_cache(keep)
      Dir.glob(File.join(CACHE, '*/')).each do |dir|
        name = File.basename(dir)
        FileUtils.rm_rf(dir) if /\A[a-z]+\z/.match?(name) &&
                                !keep.include?(name)
      end
      keep.each { FileUtils.mkdir_p(File.join(CACHE, it)) }
    end

    def initialize(options)
      @all = options.all
      @clean = options.clean
      @detailed = options.detailed
    end

    def run
      @clean ? clean : display
    end

    private

    def display
      data = selected
      puts(@detailed ? data.map { "#{it[0]}: #{it[1]}" } : data.keys)
      warn data.size.to_s.gray
    end

    def clean
      keep = selected.keys.to_set(&:to_s)
      self.class.sync_cache(keep)
      warn keep.size.to_s.gray
    end

    def selected
      data = RBON.load(File.read(Mani.symbols_path))
      @all ? data : data.select { |_, info| info[:update?] }
    end
  end
  Tasks.private_constant :Symbols
end

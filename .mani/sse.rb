# frozen_string_literal: true

# wile: os `git` permit

# ## mani sse ##
# Calculates and maintains total sum of squared errors (SSE) for trained FFNs
# over `data/PAIRS.dat`, keeping `data/FFN/` ranked and committed in git.
#   mani sse --all              # recompute, reorder, and commit all dumps
#   mani sse <number> [--force] # report cached (or --force fresh) SSE for dump
#   mani sse <path>             # evaluate candidate .ffn and promote if top 36
# Usage:
#   mani sse <number|path|--all> # ffn sum of squared errors and maintenance
module Mani
  # This file is loaded upon an :sse task request.
  class Tasks
    SSE_USAGE = [
      'Takes a dump number, a .ffn path, or --all (optional --force).',
      (0..1),
      /\A([1-9]\d*|.*\.ffn(?:\.gz)?)\z/,
      Set['all', 'force']
    ].freeze

    # :reek:UtilityFunction
    def sse(options)
      usage = Usage.new(options, *SSE_USAGE)
      target, = usage.args
      usage.error! if !target == !options.all

      Sse.run(target, options)
    end
  end

  # Serializes `mani sse` runs using a kernel flock on `<CACHE>/.SSE.lock`.
  module SseLock
    PATH = File.join(CACHE, '.SSE.lock')

    module_function

    def acquire
      FileUtils.mkdir_p(CACHE)
      File.open(PATH, File::CREAT | File::RDWR) do |file|
        file.close_on_exec = true
        lock_file(file)
        yield file
      end
    end

    def lock_file(file)
      return if file.flock(File::LOCK_EX | File::LOCK_NB)

      warn 'Waiting for another mani sse to finish...'
      file.flock(File::LOCK_EX)
    end
  end

  # Reads, validates, and updates `data/FFN/MANI-SSE-ALL.txt`.
  class SseBoard
    PATH      = File.join(Network::DIR, 'MANI-SSE-ALL.txt')
    HEADER    = /\A#\s*pairs:\s*(\d+)\z/
    MAX_DUMPS = 36

    attr_reader :pairs_count, :entries

    def self.load(path = PATH)
      return nil unless File.file?(path)

      parse_lines(File.readlines(path, chomp: true).reject(&:empty?))
    end

    def self.parse_lines(lines)
      pairs_count = HEADER.match(lines.first.to_s)&.[](1)&.to_i
      entries = lines.reject { it.start_with?('#') }.map { parse_row(it) }
      new(pairs_count, entries)
    end

    def self.parse_row(line)
      name, sse = line.split
      [name, Float(sse)]
    end

    def self.disk_name(name)
      return name if File.exist?(File.join(Network::DIR, name))

      "#{name}.gz"
    end

    def self.apply_ranking(entries, total, message)
      sorted = entries.sort_by(&:last)
      sorted.drop(MAX_DUMPS).each { FfnGit.rm(disk_name(it.first)) }
      commit_board(total, rename_entries(sorted.first(MAX_DUMPS)), message)
    end

    def self.rename_entries(kept)
      kept.each_with_index.map do |(old_name, sse), idx|
        [rename_one(old_name, idx + 1), sse]
      end
    end

    def self.rename_one(old_name, rank)
      disk = disk_name(old_name)
      base = format('%<rank>02d-%<hash>s.ffn', rank:, hash: hash_of(old_name))
      FfnGit.mv(disk, disk.end_with?('.gz') ? "#{base}.gz" : base)
      base
    end

    def self.hash_of(name)
      name.sub(/\A\d+-/, '').sub(/\.ffn(?:\.gz)?\z/, '')
    end

    def self.commit_board(total, renamed, message)
      new(total, renamed).save
      FfnGit.add(File.basename(PATH))
      FfnGit.commit(message)
    end

    def initialize(pairs_count, entries)
      @pairs_count = pairs_count
      @entries     = entries
    end

    def stale?(current_pairs) = @pairs_count != current_pairs
    def worst_sse             = @entries.last&.last

    def lookup(filename)
      @entries.assoc(filename.delete_suffix('.gz'))&.last
    end

    def lookup_hash(hash)
      @entries.find { |name, _| name.include?("-#{hash}.") }
    end

    def warn_if_stale(total)
      return unless stale?(total)

      warn 'Warning: MANI-SSE-ALL.txt is stale ' \
           "(#{@pairs_count} vs #{total} pairs); run 'mani sse --all'."
    end

    def admit(path, hash, sse)
      worst = worst_sse
      if @entries.size >= MAX_DUMPS && sse >= worst
        return warn("Did not beat ##{MAX_DUMPS} (#{worst}).")
      end

      insert_candidate(path, hash, sse)
    end

    def save(path = PATH)
      tmp = "#{path}.#{$PROCESS_ID}"
      body = @entries.map { |name, sse| "#{name} #{sse}" }
      File.write(tmp, "# pairs: #{@pairs_count}\n#{body.join("\n")}\n")
      File.rename(tmp, path)
    end

    private

    def insert_candidate(path, hash, sse)
      temp = "00-#{hash}.ffn.gz"
      Network.write_gz(path, File.join(Network::DIR, temp))
      FfnGit.add(temp)
      msg = "mani sse: promote #{hash} (#{sse.round(2)})"
      self.class.apply_ranking(@entries + [[temp, sse]], @pairs_count, msg)
    end
  end

  # Performs git-backed (or plain filesystem) updates inside `data/FFN/`.
  module FfnGit
    REL_DIR = 'data/FFN'

    module_function

    def repo? = Dir.exist?(File.join(ROOT, '.git'))

    def mv(old_name, new_name)
      return if old_name == new_name
      return git('mv', rel(old_name), rel(new_name)) if repo?

      File.rename(abs(old_name), abs(new_name))
    end

    def add(name)
      git('add', rel(name)) if repo?
    end

    def rm(name)
      return git('rm', '-q', rel(name)) if repo?

      File.delete(abs(name))
    end

    def commit(message)
      return unless repo? && dirty?

      git('commit', '--only', '--no-verify', '-q', '-m', message, '--', REL_DIR)
    end

    def dirty?
      out = IO.popen(['git', '-C', ROOT, 'status', '--porcelain', '--',
                      REL_DIR], &:read)
      !out.strip.empty?
    end

    def git(*args)
      return if system('git', '-C', ROOT, *args)

      raise "STOP: git #{args.first} failed in #{REL_DIR}"
    end

    def rel(name) = File.join(REL_DIR, name)
    def abs(name) = File.join(Network::DIR, name)
  end

  # Evaluates a single FFN over `data/PAIRS.dat` using forked workers.
  class SseEvaluator
    def self.slices(total, workers)
      base, rem = total.divmod(workers)
      Array.new(workers) do |idx|
        [(idx * base) + [idx, rem].min, base + (idx < rem ? 1 : 0)]
      end
    end

    def self.pair_count
      Pairs.open do |pairs|
        pairs.verify
        total = pairs.size
        raise 'NOINPUT: No pairs in store.' unless total.positive?

        total
      end
    end

    def initialize(path, lock_file)
      @ffn       = Network.load(path)
      @lock_file = lock_file
      @pairs     = nil
    end

    def compute
      Pairs.open do |pairs|
        pairs.verify
        @pairs = pairs
        run_workers(pairs.size)
      end
    end

    private

    def run_workers(total)
      $stdout.flush
      slices = self.class.slices(total, [ThreadPool.default_workers, total].min)
      slices.map { spawn_worker(it) }
            .sum { |pid, reader| collect_worker(pid, reader) }
    end

    def spawn_worker(slice)
      reader, writer = IO.pipe
      pid = fork_worker(slice, reader, writer)
      writer.close
      [pid, reader]
    end

    def fork_worker(slice, reader, writer)
      Process.fork do
        @lock_file&.close
        reader.close
        write_slice(writer, *slice)
        exit!(0)
      end
    end

    def write_slice(writer, offset, limit)
      writer.write(@ffn.sum_of_squared_errors(@pairs.each(offset:, limit:)))
      writer.close
    end

    # :reek:UtilityFunction
    def collect_worker(pid, reader)
      data = reader.read
      reader.close
      _, status = Process.waitpid2(pid)
      raise 'STOP: SSE worker failed.' unless status.success?

      Float(data)
    end
  end
  private_constant :SseLock, :SseBoard, :FfnGit, :SseEvaluator

  # Coordinates `mani sse` scenarios against the top-36 FFN leaderboard.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Sse
    def self.run(target, options)
      SseLock.acquire { |lock_file| new(lock_file, options).dispatch(target) }
    end

    def initialize(lock_file, options)
      @lock_file = lock_file
      @force     = options.force
    end

    def dispatch(target)
      return run_all unless target
      return run_number(target.to_i) if /\A[1-9]\d*\z/.match?(target)

      run_candidate(target)
    end

    def run_all
      files = Network.paths
      raise "NOINPUT: No .ffn files in #{Network::DIR}" if files.empty?

      total = SseEvaluator.pair_count
      SseBoard.apply_ranking(score_all(files), total,
                             "mani sse --all: #{files.size}")
    end

    def run_number(number)
      path = Network.path_for(number) ||
             raise("NOINPUT: No .ffn dump ##{number} in #{Network::DIR}")
      Network.verify(path)
      return puts(evaluate(path)) if @force

      cached_lookup(File.basename(path))
    end

    def run_candidate(path)
      raise "NOINPUT: File not found: #{path}" unless File.file?(path)

      board = require_fresh_board(SseEvaluator.pair_count)
      promote_or_report(path, board)
    end

    private

    def evaluate(path) = SseEvaluator.new(path, @lock_file).compute

    def cached_lookup(filename)
      board = SseBoard.load
      sse = board&.lookup(filename)
      return puts(evaluate(File.join(Network::DIR, filename))) unless sse

      board.warn_if_stale(SseEvaluator.pair_count)
      puts sse
    end

    # :reek:UtilityFunction
    def require_fresh_board(total)
      board = SseBoard.load
      return board if board && !board.stale?(total)

      have = board&.pairs_count || 'missing'
      raise "STOP: MANI-SSE-ALL.txt is stale (#{have} vs #{total} pairs); " \
            "run 'mani sse --all' first."
    end

    def score_all(files) = files.map { score_one(it) }

    def score_one(path)
      name = File.basename(path)
      sse  = evaluate(path)
      puts "#{name}\t#{sse}"
      $stdout.flush
      [name, sse]
    end

    def promote_or_report(path, board)
      hash = Network.digest(path)
      if (existing = board.lookup_hash(hash))
        return report_existing(existing)
      end

      evaluate_and_admit(path, hash, board)
    end

    def evaluate_and_admit(path, hash, board)
      sse = evaluate(path)
      puts sse
      board.admit(path, hash, sse)
    end

    # :reek:UtilityFunction
    def report_existing(entry)
      warn "Already ranked as #{entry.first}"
      puts entry.last
    end
  end
  Tasks.private_constant :Sse
end

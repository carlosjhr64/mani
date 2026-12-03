# frozen_string_literal: true

# ## mani training ##
# Continuously trains blank Neuronet::MLP networks (76-152-2, noisy middle
# neurons) on shuffled subsets of `data/PAIRS.dat`, evaluating each cycle
# synchronously via `mani sse`. Resets to a fresh network on promotion or
# after `<tries>` unsuccessful cycles; press Ctrl-C to stop.
#   mani training <tries> <fraction> <learning>
#   <tries>     positive integer (cycles before resetting a blank network)
#   <fraction>  decimal in [0.1, 1.0] (fraction of pairs trained per cycle)
#   <learning>  positive decimal (multiplier on `expected_nju`)
# Usage:
#   mani training <tries> <fraction> <learning> # train neural networks
module Mani
  # This file is loaded upon a :training task request.
  class Tasks
    TRAINING_MSG = 'Takes <tries> (integer >= 1), <fraction> (0.1..1.0), ' \
                   'and <learning> (> 0).'

    # :reek:UtilityFunction
    def training(options)
      config = TrainingConfig.parse(options, TRAINING_MSG)
      Training.new(config).run
    end
  end

  # Validated parameters for a `mani training` run.
  TrainingConfig = Data.define(:tries, :fraction, :learning) do
    def self.parse(options, message)
      usage = Usage.new(options, message, 3, Set.new)
      build(*usage.args) || usage.error!
    end

    def self.build(tries_s, frac_s, learn_s)
      tries    = parse_tries(tries_s)
      fraction = parse_fraction(frac_s)
      learning = parse_learning(learn_s)
      return nil unless tries && fraction && learning

      new(tries:, fraction:, learning:)
    end

    def self.parse_tries(str)
      /\A[1-9]\d*\z/.match?(str) ? str.to_i : nil
    end

    def self.parse_fraction(str)
      return nil unless /\A(?:0\.\d+|1(?:\.0+)?)\z/.match?(str)

      val = Float(str)
      val.between?(0.1, 1.0) ? val : nil
    end

    def self.parse_learning(str)
      return nil unless /\A\d+(?:\.\d+)?\z/.match?(str)

      val = Float(str)
      val.positive? ? val : nil
    end
  end

  # Helper utilities for constructing networks and checking the SSE board.
  module TrainingSupport
    SIZES      = [76, 152, 2].freeze
    BOARD_PATH = File.join(Network::DIR, 'MANI-SSE-ALL.txt')

    module_function

    def blank_network
      mlp = Neuronet::MLP.new(*SIZES,
                              middle_neuron: Neuronet::NoisyMiddleNeuron)
      mlp.middle_layer.antithesis
      mlp.output_layer.average
      mlp
    end

    def promoted?(hash, board_path = BOARD_PATH)
      return false unless File.file?(board_path)

      marker = "-#{hash}."
      File.foreach(board_path).any? do |line|
        !line.start_with?('#') && line.include?(marker)
      end
    end

    def format_duration(seconds)
      mins, secs = seconds.to_i.divmod(60)
      hrs, mins  = mins.divmod(60)
      return format('%<h>d:%<m>02d:%<s>02d', h: hrs, m: mins, s: secs) if
        hrs.positive?

      format('%<m>02d:%<s>02d', m: mins, s: secs)
    end

    def since(start) = Time.now - start

    def verified_total(store)
      store.verify
      total = store.size
      raise 'NOINPUT: No pairs in store.' unless total.positive?

      total
    end

    def sample_indices(total, fraction)
      (0...total).to_a.sample([(total * fraction).to_i, 1].max)
    end
  end

  # Runtime paths and callbacks for `Tasks::Training`.
  TrainingEnv = Data.define(:export_path, :board_path, :evaluator, :pairs) do
    def self.default
      new(
        export_path: File.join(CACHE, "training-#{$PROCESS_ID}.ffn"),
        board_path: TrainingSupport::BOARD_PATH,
        evaluator: ->(path) { system('mani', 'sse', path) }, # permit
        pairs: nil
      )
    end
  end
  private_constant :TrainingConfig, :TrainingSupport, :TrainingEnv

  # Runs continuous blank-network training cycles evaluated by `mani sse`.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Tasks::Training
    def initialize(config, env = TrainingEnv.default)
      @config = config
      @env    = env
      @today  = nil
    end

    def run
      path = @env.export_path
      FileUtils.mkdir_p(File.dirname(path))
      loop { run_network }
    rescue Interrupt
      warn "\nTraining stopped."
    ensure
      FileUtils.rm_f(path)
    end

    def run_network(mlp = TrainingSupport.blank_network)
      limit = @config.tries
      puts 'New network.'.colorize(:blue)
      return :promoted if (1..limit).any? { attempt_cycle?(mlp, it) }

      exhausted(limit)
    end

    def train_cycle(mlp)
      store = @env.pairs
      return train_with_store(mlp, store) if store

      Pairs.open { train_with_store(mlp, it) }
    end

    private

    def attempt_cycle?(mlp, attempt)
      log_date_header
      elapsed = timed_cycle(mlp, attempt)
      puts TrainingSupport.format_duration(elapsed)
      evaluate?(mlp)
    end

    def timed_cycle(mlp, attempt)
      start = Time.now
      print "#{start.strftime('%a %H:%M')} [#{attempt}/#{@config.tries}]... "
      $stdout.flush
      train_cycle(mlp)
      TrainingSupport.since(start)
    end

    def train_with_store(mlp, store)
      total   = TrainingSupport.verified_total(store)
      indices = TrainingSupport.sample_indices(total, @config.fraction)
      nju     = @config.learning * mlp.expected_nju
      indices.each { mlp.train(*store[it], nju:) }.size
    end

    # :reek:UtilityFunction
    def exhausted(limit)
      puts "Limit reached (#{limit}). Resetting...".colorize(:blue)
      :exhausted
    end

    def evaluate?(mlp)
      path = @env.export_path
      mlp.export_to_file(path)
      hash = Network.digest(path)
      raise 'STOP: mani sse failed.' unless @env.evaluator.call(path)

      promoted?(hash)
    end

    def promoted?(hash)
      return false unless TrainingSupport.promoted?(hash, @env.board_path)

      puts "Promoted (#{hash})! Resetting...".colorize(:green)
      true
    end

    def log_date_header
      today = Date.today
      return if @today == today

      @today = today
      puts today.to_s.colorize(:blue)
    end
  end
  Tasks.private_constant :Training
end

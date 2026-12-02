# frozen_string_literal: true

# Mani namespace.
module Mani
  using ManiRefinements

  PASCAL_KEY = ->(str) { str.pascal_case.to_sym }

  def self.autoloads
    Dir.glob("#{__dir__}/autoloads/*.rb")
       .map { File.basename(it, '.rb') }
       .each { autoload PASCAL_KEY[it], File.join(__dir__, "autoloads/#{it}") }
  end

  # The Run class is responsible for executing the Mani application.
  # :reek:UncommunicativeVariableName e is standard
  class Run
    include Sysexits

    def self.load_task(task)
      if File.file?("#{CUSTOM}/#{task}.rb")
        require File.expand_path("#{CUSTOM}/#{task}.rb")
      else
        require_relative "tasks/#{task}"
      end
    end

    def initialize(options)
      @options = options
      @error = nil
      require_relative 'requires'
      Mani.autoloads
      @tasks = Mani::Tasks.new
      run
    rescue StandardError, ScriptError => e
      @error = e
      handle_error
    end

    private

    def run
      return dispatch_no_task unless (name = @options.task)

      @options.to_h.store('task', task = @tasks.find(name))
      # The 'list:' prefix tells UsageError to prepend Help[:list] usage.
      raise UsageError, "list: No tasks matched '#{name}'" unless task

      Run.load_task(task)
      @tasks.method(task).call(@options)
    end

    def dispatch_no_task
      options_empty? ? man : OptionsDictionary.new(@options)
    end

    def options_empty?
      keys = @options.to_h.keys
      (keys.grep(String) - %w[task args]).empty?
    end

    def man
      path = File.join(Mani::ROOT, 'man/mani.1')
      if $stdout.tty? && File.file?(path)
        exec('man', '-l', path)
      else
        path = File.join(Mani::ROOT, 'man/mani.md')
        puts File.read(path) if File.exist?(path)
      end
    end

    def handle_error
      case @error
      when Errno::EPIPE
        # Downstream reader closed output pipe early, e.g. piping to head.
        exit EX_OK
      when UsageError
        handle_usage_error
      when RuntimeError
        handle_runtime_error
      else
        handle_software_error
      end
    end

    def handle_runtime_error
      code, msg = Sysexits.code_msg(@error.message)
      warn msg.red unless msg.empty?
      exit code
    end

    def handle_usage_error
      msg = @error.message
      lines = msg.lines.map(&:chomp)
      lines = lines[...-1].map(&:blue) << lines[-1]&.red
      warn lines.compact.join("\n")
      exit EX_USAGE
    end

    def handle_software_error
      if (backtrace = @error.backtrace)
        warn backtrace[0..3].reverse.join("\n").blue
      end
      warn @error.message.red
      exit EX_SOFTWARE
    end
  end
end

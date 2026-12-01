# frozen_string_literal: true

# Mani namespace.
module Mani
  # Scrape help documentation from task files.
  module Help
    def self.task_file(task)
      custom = File.expand_path("#{CUSTOM}/#{task}.rb")
      file = File.file?(custom) ? custom : "#{__dir__}/tasks/#{task}.rb"
      return file if File.file?(file)

      raise ArgumentError, "does not exist: #{file}"
    end
    private_class_method :task_file

    def self.scrape_help(task)
      continue = false
      File.foreach(task_file(task)) do |line|
        next unless continue ||= /^# #/.match?(line)
        break unless /^#/.match?(line)

        yield(line[2..] || '')
      end
    end

    def self.[](task)
      help = String.new
      scrape_help(task) { help << it }
      help.empty? ? nil : help
    end

    def self.usage(task)
      usage = "mani #{task}"
      scrape_help(task) do |line|
        text = line.strip
        usage = text unless text.empty?
      end
      usage
    end
  end
end

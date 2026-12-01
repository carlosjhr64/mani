# frozen_string_literal: true

# ## mani help ##
# Usage:
#   mani help [<task>+] # show task's help
module Mani
  # This file is loaded upon a :help task request.
  class Tasks
    HELP_USAGE = ['Takes one or more tasks.', Set[]].freeze

    def help(options)
      usage = Usage.new(options, *HELP_USAGE)
      tasks = usage.args&.map do |tsk|
        find(tsk) || warn("Missing task: #{tsk}".yellow)
      end&.compact || %i[help list]
      usage.error!('No tasks matched.') if tasks.empty?

      display_help(tasks)
    end

    def display_help(tasks)
      puts
      tasks.each do |task|
        puts Help[task]
        puts
      end
    end
  end
end

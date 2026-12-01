# frozen_string_literal: true

# wile: os `tput`

# Mani namespace.
module Mani
  # Utility methods for the Mani project.
  module ManiRefinements
    def self.measure_items(list)
      list.map do |item|
        str = item.to_s
        [str, str.gsub(ANSI_SGR, '').length]
      end
    end

    def self.format_row(slice, max)
      slice.map { |str, size| "#{str}#{' ' * (max - size)}" }.join
    end

    def self.format_columns(list, width, padding)
      items = measure_items(list)
      max = items.map(&:last).max + padding
      div = [width / max, 1].max
      items.each_slice(div).map { format_row(it, max) }
    end

    def self.word_regexp(name)
      tail = name[-1]
      return /\b#{Regexp.escape(name)}\b/ unless '!=?'.include?(tail)

      /\b#{Regexp.escape(name[...-1])}[#{tail}]/
    end

    # category: array

    refine Array do
      def display(width: `tput cols 2>/dev/null`.to_i, padding: 2, io: $stdout)
        return if empty?

        ManiRefinements.format_columns(self, width, padding).each { io.puts it }
      end

      def unique = length == 1 ? first : nil
    end

    # category: enumerable

    refine Enumerable do
      def first_truthy_value
        each { (truthy = yield it) and return truthy }
        nil
      end
    end

    # category: file

    refine File.singleton_class do
      # Matches a regexp against file contents, raising if no match is found.
      def match!(filename, regexp)
        regexp.match(read(filename)) or raise "no match: #{regexp} #{filename}"
      end

      def sub!(filename, regexp, sub)
        string = read(filename).sub!(regexp, sub)
        write(filename, string) if string
      end
    end

    # category: object

    refine Object do
      def as = yield self
    end

    # category: string

    refine String do
      def name_split = split(/[_-]|(?=[A-Z])/)

      def pascal_case = name_split.map(&:capitalize).join
      alias_method :title_case, :pascal_case

      def snake_case(str = '_') = name_split.map(&:downcase).join(str)

      def camel_case = pascal_case.sub(/\A./, &:downcase)

      def kebab_case = snake_case('-')
    end
  end
end

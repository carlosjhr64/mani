# frozen_string_literal: true

# Mani namespace.
module Mani
  # Refinements used internally by Mani::Run and Mani::Tasks.
  module ManiRefinements
    refine Array do
      def unique = length == 1 ? first : nil
    end

    refine String do
      def pascal_case = split(/[_-]|(?=[A-Z])/).map(&:capitalize).join
    end
  end
end

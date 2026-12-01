# frozen_string_literal: true

module Mani
  # OptionsDictionary holds metadata for Mani's CLI options and reports
  # on their usage when invoked without a task (e.g. `mani --years=4`).
  # rubocop:disable-next Metrics/ClassLength
  class OptionsDictionary
    PATTERNS = {
      'WORD' => /\A[\w-]+\z/,
      'DECIMAL' => /\A\d+(\.\d+)?\z/,
      'DECIMALS' => /\A\d+(\.\d+)?(,\d+(\.\d+)?)*\z/,
      'INTEGER' => /\A[1-9]\d*\z/
    }.freeze

    OPTIONS = {
      'all' => {
        desc: 'Operate on all applicable symbols or dumps',
        type: nil,
        tasks: %w[candle forecasts history mma pairs sse stddev symbols]
      },
      'clean' => {
        desc: 'Sync cache symbol directories to the :update? list',
        type: nil,
        tasks: %w[symbols]
      },
      'color' => {
        desc: 'Filter signals by color (green, red, default)',
        type: 'WORD',
        tasks: %w[signals]
      },
      'detailed' => {
        desc: 'Show full symbol metadata entries',
        type: nil,
        tasks: %w[symbols]
      },
      'dividend' => {
        desc: 'Scale factor for dividend markers',
        type: 'DECIMAL',
        tasks: %w[plot]
      },
      'force' => {
        desc: 'Bypass safety or freshness checks',
        type: nil,
        tasks: %w[buy daily delete history sell sse]
      },
      'format' => {
        desc: 'Output format (USAGE, DICTIONARY, NAME, CODE)',
        type: 'WORD',
        tasks: %w[list]
      },
      'help' => {
        desc: 'Show CLI usage summary',
        type: nil,
        tasks: %w[mani]
      },
      'levels' => {
        desc: 'Comma-separated horizontal price levels for ytics',
        type: 'DECIMALS',
        tasks: %w[plot]
      },
      'limit' => {
        desc: 'Cap number of FFN dumps used',
        type: 'INTEGER',
        tasks: %w[daily stddev]
      },
      'mult' => {
        desc: 'Multiplier for sweet-zone standard deviation',
        type: 'DECIMAL',
        tasks: %w[signals]
      },
      'png' => {
        desc: 'Write PNG image to stdout instead of a Qt window',
        type: nil,
        tasks: %w[plot]
      },
      'precision' => {
        desc: 'Minimum percentage spacing between ytics',
        type: 'DECIMAL',
        tasks: %w[plot]
      },
      'spot' => {
        desc: 'Override spot price',
        type: 'DECIMAL',
        tasks: %w[plot]
      },
      'spread' => {
        desc: 'Minimum expected weekly profitability (%)',
        type: 'DECIMAL',
        tasks: %w[signals]
      },
      'sweet' => {
        desc: 'Show only sweet-zone symbols',
        type: nil,
        tasks: %w[signals]
      },
      'ticks' => {
        desc: 'Number of historical bars to plot',
        type: 'INTEGER',
        tasks: %w[plot]
      },
      'version' => {
        desc: 'Show Mani version number',
        type: nil,
        tasks: %w[mani]
      },
      'years' => {
        desc: 'Lookback window in years',
        type: 'INTEGER',
        tasks: %w[portfolio stats]
      }
    }.freeze

    def initialize(options)
      options.to_h.each do |key, value|
        next unless (entry = OPTIONS[key.to_s])

        report(key, value, entry)
      end
    end

    private

    def report(key, value, entry)
      type, desc, tasks = entry.values_at(:type, :desc, :tasks)
      puts [
        type ? "--#{key}=#{Array(value).join(',')}" : "--#{key}",
        "  Description: #{desc}",
        ("  Pattern:     #{type} (/#{PATTERNS[type].source}/)" if type),
        "  Tasks:       #{tasks.join(', ')}"
      ].compact
    end
  end
end

Gem::Specification.new do |s|
  ## INFO ##
  s.name     = 'mani'
  s.version  = '0.0.261201'
  s.homepage = 'https://github.com/carlosjhr64/mani'
  s.author   = 'CarlosJHR64'
  s.email    = 'carlosjhr64@gmail.com'
  s.date     = '2026-12-01'
  s.licenses = ['MIT']
  ## DESCRIPTION ##
  s.summary  = <<~SUMMARY
    **Mani** is a Ruby command-line tool for personal stock and crypto market
    analysis, neural-network weekly price forecasting, signal screening, charting,
    and portfolio tracking.
  SUMMARY
  s.description = <<~DESCRIPTION
    **Mani** is a Ruby command-line tool for personal stock and crypto market
    analysis, neural-network weekly price forecasting, signal screening, charting,
    and portfolio tracking.

    It fetches end-of-day and crypto history from the Tiingo API, runs an ensemble
    of 36 feed-forward neural networks (`neuronet`) to produce weekly high/low
    forecasts and error bands, and renders terminal reports or `gnuplot` charts.
  DESCRIPTION
  ## FILES ##
  s.require_paths = ['lib']
  s.files = %w[
    .version
    CREDITS.md
    NOTES.md
    README.md
    bin/mani
    data/FFN/01-085a0909df2cb4bf.ffn.gz
    data/FFN/02-c0f1b1085dc9e891.ffn.gz
    data/FFN/03-ba1edd641ef73165.ffn.gz
    data/FFN/04-40f636ef74db3fdc.ffn.gz
    data/FFN/05-36e5d9a6c8588009.ffn.gz
    data/FFN/06-9b67d1d416f080d2.ffn.gz
    data/FFN/07-c3ad89b1e24b5a84.ffn.gz
    data/FFN/08-54d5dcb865627b33.ffn.gz
    data/FFN/09-cb798210b9154d30.ffn.gz
    data/FFN/10-1d85efb627e54071.ffn.gz
    data/FFN/11-8869925ccd4050a0.ffn.gz
    data/FFN/12-5db5ac1e54002c2d.ffn.gz
    data/FFN/13-9768955b0dd21e38.ffn.gz
    data/FFN/14-0efa5888721908fa.ffn.gz
    data/FFN/15-74a0a1a155a715ae.ffn.gz
    data/FFN/16-0da37e325304c7c3.ffn.gz
    data/FFN/17-931c6825d9ffaea5.ffn.gz
    data/FFN/18-551410c122273aa1.ffn.gz
    data/FFN/19-bbcfad3fcf499010.ffn.gz
    data/FFN/20-3b73839111f230b3.ffn.gz
    data/FFN/21-751921aeeee50796.ffn.gz
    data/FFN/22-e63232ce34929e92.ffn.gz
    data/FFN/23-66b0e6dd38c5d2d8.ffn.gz
    data/FFN/24-8b652bd4dba01f46.ffn.gz
    data/FFN/25-086dd0131da1de32.ffn.gz
    data/FFN/26-d0a19d9e10f09941.ffn.gz
    data/FFN/27-27896fb87cbe4cc7.ffn.gz
    data/FFN/28-b45aa1292648148a.ffn.gz
    data/FFN/29-b2d44acc6d2c2312.ffn.gz
    data/FFN/30-f2896e70e71104b7.ffn.gz
    data/FFN/31-1dfa04990a132d6f.ffn.gz
    data/FFN/32-66373de2a0b6d571.ffn.gz
    data/FFN/33-1a24ae9addcb8091.ffn.gz
    data/FFN/34-440fdb2824f6422f.ffn.gz
    data/FFN/35-e33d020c5e7e7c51.ffn.gz
    data/FFN/36-11d0b77eefbd4447.ffn.gz
    data/FFN/MANI-SSE-ALL.txt
    data/SYMBOLS.rbon
    dependencies.txt
    lib/mani.rb
    lib/mani/autoloads/get.rb
    lib/mani/autoloads/linear_regression.rb
    lib/mani/autoloads/network.rb
    lib/mani/autoloads/options_dictionary.rb
    lib/mani/autoloads/pairs.rb
    lib/mani/autoloads/registry.rb
    lib/mani/autoloads/samples.rb
    lib/mani/autoloads/scale.rb
    lib/mani/autoloads/stats.rb
    lib/mani/autoloads/thread_pool.rb
    lib/mani/autoloads/trade.rb
    lib/mani/help.rb
    lib/mani/mani_refinements.rb
    lib/mani/requires.rb
    lib/mani/run.rb
    lib/mani/sysexits.rb
    lib/mani/tasks.rb
    lib/mani/tasks/add.rb
    lib/mani/tasks/buy.rb
    lib/mani/tasks/candle.rb
    lib/mani/tasks/daily.rb
    lib/mani/tasks/delete.rb
    lib/mani/tasks/forecasts.rb
    lib/mani/tasks/help.rb
    lib/mani/tasks/history.rb
    lib/mani/tasks/list.rb
    lib/mani/tasks/mma.rb
    lib/mani/tasks/plot.rb
    lib/mani/tasks/portfolio.rb
    lib/mani/tasks/sell.rb
    lib/mani/tasks/signals.rb
    lib/mani/tasks/stats.rb
    lib/mani/tasks/stddev.rb
    lib/mani/tasks/symbols.rb
    lib/mani/tasks/toggle.rb
    lib/mani/usage.rb
    lib/mani/usage_error.rb
    lib/mani/utilities.rb
    lib/mani/utilities_refinements.rb
    man/mani.1
    man/mani.md
    pkg/README.md
  ]
  s.executables << 'mani'
  ## REQUIREMENTS ##
  s.add_runtime_dependency 'colorize', '~> 1.1', '>= 1.1.0'
  s.add_runtime_dependency 'csv', '~> 3.3', '>= 3.3.5'
  s.add_runtime_dependency 'help_parser', '~> 9.0', '>= 9.0.240926'
  s.add_runtime_dependency 'neuronet', '~> 9.0', '>= 9.0.251116'
  s.add_runtime_dependency 'rbon', '~> 0.2', '>= 0.2.221217'
  s.add_runtime_dependency 'web_api', '~> 2.0', '>= 2.0.221220'
  s.requirements << 'apt-get: 2.6'
  s.requirements << 'dpkg-query: 1.21'
  s.requirements << 'fish: 4.9'
  s.requirements << 'gnuplot: 5.4'
  s.requirements << 'rbenv: 1.3'
  s.required_ruby_version = '~> 4.0', '>= 4.0.0'
  s.requirements << 'sudo: 1.9'
  s.requirements << 'tput: 6.4'
  s.requirements << 'uname: 9.1'
end

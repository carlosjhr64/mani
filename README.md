# Mani

* [VERSION 0.0.261223](https://github.com/carlosjhr64/mani/releases)
* [github](https://www.github.com/carlosjhr64/mani)

![$SPY plot](img/spy.png)

## DESCRIPTION

**Mani** is a Ruby command-line tool for personal stock and crypto market
analysis, neural-network weekly price forecasting, signal screening, charting,
and portfolio tracking.

It fetches end-of-day and crypto history from the Tiingo API, runs an ensemble
of 36 feed-forward neural networks (`neuronet`) to produce weekly high/low
forecasts and error bands, and renders terminal reports or `gnuplot` charts.

## INSTALL

* Ruby version: `>= 4.0`
* `gnuplot` (optional, for `mani plot`)
* `git` (for tracking `data/FFN/` rankings in `mani sse`)

```console
$ git clone --depth 1 https://github.com/carlosjhr64/mani.git
$ cd mani
$ bundle install
```

Add your Tiingo API token to `~/.cache/mani/.TOKEN` (override cache dir with
`MANI_CACHE`). On first run, `mani` copies `data/SYMBOLS.rbon` to
`~/.config/mani/SYMBOLS.rbon` (override with `MANI_SYMBOLS`).

## SYNOPSIS

* Run `mani` plain for the man-page

```console
$ mani list #>>

# Update training pairs database:
  mani  pairs  [<symbol>] [--all]
# Ffn sum of squared errors and maintenance:
  mani  sse  <number|path|--all>
# Train neural networks:
  mani  training  <tries> <fraction> <learning>
# Add symbol to symbols.rbon:
  mani  add  <symbol> [<name>]
# Increment symbol holding:
  mani  buy  <symbol> <amount> [--force]
# Compute forecast candle for symbol:
  mani  candle  [<symbol>] [--all]
# Run daily update pipeline:
  mani  daily  [--force] [--limit=INTEGER]
# Delete symbol and its cache data:
  mani  delete  <symbol> [--force]
# Generate forecasts for symbol:
  mani  forecasts  [<symbol>] [--all]
# Show task's help:
  mani  help  [<task>+]
# Download history for symbol:
  mani  history  [<symbol>] [--all] [--force]
# List tasks(by match):
  mani  list  [<match>+] [--format=WORD]
# Compute mma for symbol:
  mani  mma  [<symbol>] [--all]
# Plot symbol chart:
  mani  plot  <symbol> [:options+]
# Show portfolio report (default 4 years):
  mani  portfolio  [--years=INT]
# Decrement symbol holding:
  mani  sell  <symbol> <amount> [--force]
# Sweet stock picks:
  mani  signals  [<symbol>+] [:options+]
# Show symbol stats (default 4 years):
  mani  stats  <symbol> [--years=INT]
# Compute forecast stddev:
  mani  stddev  [<symbol>] [--all] [--limit=INTEGER]
# List or clean symbols:
  mani  symbols  [--all] [--detailed] [--clean]
# Toggle symbol update flag:
  mani  toggle  <symbol>

```
## HELP
```console
$ mani --help #>>
## mani ##
Usage:
  mani [<task=WORD> [<args>+]] [:options+]
Options:
  -h --help
  -v --version
  -a --all
  --clean
  --color=WORD
  --detailed
  --dividend=DECIMAL
  -f --force
  --format=WORD
  --precision=DECIMAL
  --levels=DECIMALS
  --limit=INTEGER
  --mult=DECIMAL
  --spot=DECIMAL
  --spread=DECIMAL
  --sweet
  --ticks=INTEGER
  --years=INTEGER
  --png
Types:
  WORD      /\A[\w-]+\z/
  DECIMAL   /\A\d+(\.\d+)?\z/
  DECIMALS  /\A\d+(\.\d+)?(,\d+(\.\d+)?)*\z/
  INTEGER   /\A[1-9]\d*\z/
```
## LICENSE

Copyright (c) 2026 CarlosJHR64

Permission is hereby granted, free of charge,
to any person obtaining a copy of this software and
associated documentation files (the "Software"),
to deal in the Software without restriction,
including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and
to permit persons to whom the Software is furnished to do so,
subject to the following conditions:

The above copyright notice and this permission notice
shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS",
WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH
THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## [CREDITS](CREDITS.md)

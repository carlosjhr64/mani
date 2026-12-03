# mani

## NAME

mani -- personal market data, neural-network forecasting, and portfolio CLI

## SYNOPSIS

`mani [<task> [<args>+]] [:options+]`

## DESCRIPTION

**Mani** is a Ruby command-line tool for personal stock and cryptocurrency
market analysis. It downloads end-of-day and crypto price history from the
Tiingo API, computes modified moving averages (MMA), runs an ensemble of 36
trained feed-forward neural networks (`neuronet`) to produce weekly high/low
forecasts and directional error bands, screens buy/sell signals, plots charts
via `gnuplot`, tracks portfolio valuation and risk-adjusted sizing, and
maintains the binary training-pairs database and ranked FFN leaderboard.

## TASKS

### Data & Forecast Pipeline

- `daily [--force] [--limit=INTEGER]`
  Runs the full daily update pipeline: cleans unmaintained symbol caches via
  `mani symbols --clean`, downloads history sequentially for every symbol
  marked `update?: true` in `SYMBOLS.rbon`, and overlaps parallel worker
  threads running `mma`, `forecasts`, `stddev`, and `candle`. Use `--force` to
  re-fetch today-fresh histories and `--limit=INT` to cap the `.ffn` count used
  by `stddev`.

- `history [<symbol>] [--all] [--force]`
  Downloads price history (`history.csv`) and dividends (`dividends.csv`) from
  Tiingo for one symbol or all cached symbols (`--all`, sequential to respect
  Tiingo's 50 requests/hour rate limit). Skips symbols already updated today
  unless `--force` is given.

- `mma [<symbol>] [--all]`
  Computes weekly, biweekly, monthly, quarterly, half-year, and yearly modified
  moving averages (`mma.csv`) from `history.csv`. Uses `ThreadPool` on `--all`.

- `forecasts [<symbol>] [--all]`
  Runs all `data/FFN/*.ffn` networks against the latest scaled input window
  to produce weekly high/low predictions (`forecasts.csv`). Uses `ThreadPool`
  on `--all`.

- `stddev [<symbol>] [--all] [--limit=INTEGER]`
  Computes directional log-error standard deviations (`stddev.csv`) across
  historical samples for each network (optionally capped by `--limit`). Uses
  `ThreadPool` on `--all`.

- `candle [<symbol>] [--all]`
  Combines `forecasts.csv` and `stddev.csv` into an expected weekly forecast
  candle (`candle.csv`). Uses `ThreadPool` on `--all`.

### Analysis, Screening & Visualization

- `signals [<symbol>+] [--color=WORD] [--mult=DECIMAL] [--spread=DECIMAL] [--sweet]`
  Screens maintained symbols (or explicit symbols) for weekly buy (`green`) or
  sell (`red`) signals using `candle.csv`, `forecasts.csv`, `mma.csv`, and
  `SYMBOLS.rbon`. Displays expected high/low ranges, profitability, MMA values,
  and blue-highlighted share/net totals for held positions.

- `portfolio [--years=INTEGER]`
  Reports total portfolio value, geometric mean value and pack intervals, and
  per-holding trend metrics (Sharpe, PPY, yield, sigma, R-squared, Pearson,
  weight). For color-banded overweight/underweight holdings, reports
  `Amount: <amount>(<estimate>)` showing the target share count to flip the
  header to default. Defaults to 4 years.

- `stats <symbol> [--years=INTEGER]`
  Displays log-linear regression trend statistics, annualized return (PPY),
  trailing 365-day dividend yield, volatility (sigma), Sharpe ratio, R-squared,
  Pearson correlation, and sizing weight for a single cached symbol. Defaults
  to 4 years.

- `plot <symbol> [--ticks=INTEGER] [--spot=DECIMAL] [--levels=DECIMALS] [--precision=DECIMAL] [--dividend=DECIMAL] [--png]`
  Plots price financebars (or close lines for `>= 131` ticks), MMA curves,
  spot price, optional dividend markers, forecast scatter, and forecast candle
  using `gnuplot`. Renders in a Qt window titled `"mani: <symbol>"` or writes
  PNG to stdout with `--png`.

- `add <symbol> [<name>]`
  Validates `<symbol>` against Tiingo's metadata endpoint, fetches its name
  (unless overridden by `<name>`), and adds it to `SYMBOLS.rbon` with
  `amount: 0` and `update?: false` (keeping keys sorted). Raises `STOP:` if
  already present.

- `delete <symbol> [--force]`
  Deletes `<symbol>` from `SYMBOLS.rbon` and removes `~/.cache/mani/<symbol>/`.
  Raises `STOP:` if absent, or if `amount:` is non-zero unless `--force` is
  given.

- `toggle <symbol>`
  Toggles `update?:` for `<symbol>` in `SYMBOLS.rbon`. Raises `STOP:` if
  absent, or if enabling would exceed the 50-symbol active limit.

- `buy <symbol> <amount> [--force]`
  Increments `amount:` for `<symbol>` in `SYMBOLS.rbon` using exact decimal
  arithmetic. Rejects symbols with `update?: false` unless `--force` is given.

- `sell <symbol> <amount> [--force]`
  Decrements `amount:` for `<symbol>` in `SYMBOLS.rbon`. Rejects shorts
  (negative total) and symbols with `update?: false` unless `--force` is given.

- `symbols [--all] [--detailed] [--clean]`
  Lists symbols marked `update?: true` (or all symbols with `--all`; full RBON
  entries with `--detailed`). With `--clean`, removes unmaintained symbol
  directories under `~/.cache/mani/` and creates directories for maintained
  symbols.

### Training Data & FFN Maintenance (`.mani/`)

- `pairs [<symbol>] [--all]`
  Builds post-warmup training `[input, output]` pairs from cached symbol data
  and appends deduplicated 624-byte IEEE-754 records to `data/PAIRS.dat`
  with SHA-256 index `data/PAIRS.idx`.

- `sse <number|path|--all> [--force]`
  Computes total sum of squared errors (SSE) for trained FFNs over all records
  in `data/PAIRS.dat` using parallel forked workers, serialized via
  `~/.cache/mani/.SSE.lock`.
  - `--all`: recomputes all `data/FFN/*.ffn` dumps, reorders them by
    ascending SSE, updates `MANI-SSE-ALL.txt`, and commits `data/FFN/` in
    git.
  - `<number>`: verifies checksum and prints the cached SSE from
    `MANI-SSE-ALL.txt` (or recomputes fresh with `--force`).
  - `<path>`: requires a fresh `MANI-SSE-ALL.txt`, short-circuits if the
    candidate hash is already ranked, otherwise evaluates SSE and promotes the
    candidate into the top 36 (dropping `#37`) and commits `data/FFN/`.

- `training <tries> <fraction> <learning>`
  Continuously trains blank `Neuronet::MLP` networks (`76-152-2` with
  `NoisyMiddleNeuron`) on shuffled subsets of `data/PAIRS.dat`, evaluating each
  exported cycle synchronously via `mani sse`. Resets to a fresh network on
  promotion or after `<tries>` unsuccessful cycles; press `Ctrl-C` to stop.
  - `<tries>`: positive integer (`>= 1`).
  - `<fraction>`: decimal in `[0.1, 1.0]` of pairs trained per cycle.
  - `<learning>`: positive decimal multiplier on `expected_nju`.

### Built-in Tasks

- `list [<match>+] [--format=WORD]`
  Lists available tasks, optionally filtered by pattern or formatted via
  `--format`.

- `help [<task>+]`
  Displays task-specific usage and options.

## OPTIONS

- `-h`, `--help`: Show CLI usage summary.
- `-v`, `--version`: Show Mani version number.
- `-a`, `--all`: Operate on all applicable symbols or `.ffn` dumps.
- `--clean`: Sync `~/.cache/mani/<symbol>/` directories to the `:update?` list.
- `--color=WORD`: Filter `signals` by signal color (`green`, `red`, `default`).
- `--detailed`: Show full symbol metadata in `symbols`.
- `--dividend=DECIMAL`: Scale factor for dividend markers in `plot`.
- `-f`, `--force`: Force fresh download (`history`/`daily`) or fresh SSE
  recomputation (`sse <number>`).
- `--format=WORD`: Output format for `list`.
- `--levels=DECIMALS`: Comma-separated horizontal price levels for `plot`
  ytics.
- `--limit=INTEGER`: Cap number of `.ffn` dumps used in `stddev`/`daily`.
- `--mult=DECIMAL`: Multiplier for sweet-zone standard deviation in `signals`.
- `--png`: Output PNG image on stdout instead of a Qt window in `plot`.
- `--precision=DECIMAL`: Minimum percentage spacing between ytics in `plot`.
- `--spot=DECIMAL`: Override spot price in `plot`.
- `--spread=DECIMAL`: Minimum expected weekly profitability (%) in `signals`.
- `--sweet`: Show only sweet-zone symbols in `signals`.
- `--ticks=INTEGER`: Number of historical bars to display in `plot`.
- `--years=INTEGER`: Lookback window in years for `stats` and `portfolio`.

## ENVIRONMENT

- `MANI_CACHE`: Explicit path to cache directory (highest priority).
- `XDG_CACHE_HOME`: Base cache directory for `$XDG_CACHE_HOME/mani` (defaults
  to `~/.cache`).
- `MANI_SYMBOLS`: Explicit path to `SYMBOLS.rbon` (highest priority).
- `XDG_CONFIG_HOME`: Base config directory for `$XDG_CONFIG_HOME/mani/SYMBOLS.rbon`
  (defaults to `~/.config`).
- `NO_COLOR`: When non-empty, disables ANSI color output.

## FILES

- `~/.config/mani/SYMBOLS.rbon`: User symbol registry and portfolio holdings
  (bootstrapped from `data/SYMBOLS.rbon` on first run if absent).
- `data/SYMBOLS.rbon`: Sanitized default symbol registry template (all
  `amount: 0`).
- `~/.cache/mani/.TOKEN`: Tiingo API authentication token.
- `~/.cache/mani/<symbol>/*.csv`: Per-symbol cached `history.csv`,
  `dividends.csv`, `mma.csv`, `forecasts.csv`, `stddev.csv`, and `candle.csv`.
- `data/FFN/<order>-<sha256[0,16]>.ffn.gz`: Curated, checksum-named
  gzip-compressed trained feed-forward neural networks (tracked in git;
  uncompressed `.ffn` files are also supported).
- `data/FFN/MANI-SSE-ALL.txt`: Pair-count-stamped SSE leaderboard for the
  curated FFN ensemble (tracked in git).
- `data/PAIRS.dat`, `data/PAIRS.idx`: Fixed-width binary training-pairs
  store and 32-byte SHA-256 deduplication index (gitignored).
- `~/.cache/mani/.SSE.lock`: Kernel `flock` file serializing `mani sse` runs.

## EXIT STATUS

- `0`: Success.
- `64`: Usage error (`EX_USAGE`) -- invalid arguments or flags.
- `65`: Data error (`EX_DATAERR`) -- corrupt CSV, bad FFN header/checksum, or
  invalid numeric data.
- `66`: Missing input (`EX_NOINPUT`) -- missing cache, `.ffn` file, or pairs
  store.
- `70`: Operational stop (`STOP:`) -- failed sub-step, stale leaderboard, or
  git failure.

## EXAMPLES

```console
$ mani daily
$ mani signals --sweet --spread=2
$ mani portfolio --years=4
$ mani plot spy --ticks=60 --levels=550,600
$ mani pairs --all
$ mani sse --all
$ mani sse tmp/candidate.ffn
$ mani training 5 0.25 1.0
```

## SEE ALSO

`ruby`(1), `gnuplot`(1), `git`(1)

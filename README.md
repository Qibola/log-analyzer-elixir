# log-analyzer-elixir

A command-line tool that summarizes large log files, written in Elixir.
It is a learning project for pattern matching, pipes, streams and ExUnit.

## Log format

Each line is an ISO 8601 timestamp with an offset, a level and a message:

```
2026-12-02T10:15:30Z [ERROR] Payment service timed out
2026-12-02T10:15:31+02:00 info Cache warmed
```

Levels are `DEBUG`, `INFO`, `WARN` (or `WARNING`) and `ERROR`, with or without
brackets, in any case.

## Usage

The project has no dependencies yet. From the repo root:

```
mix test
```

Parse a single line in `iex -S mix`:

```elixir
LogAnalyzer.Parser.parse_line("2026-12-02T10:15:30Z [ERROR] Disk full")
#=> {:ok, %LogAnalyzer.Entry{level: :error, message: "Disk full", ...}}
```

Summarize a whole file. It is streamed line by line, so it can be larger
than memory:

```elixir
summary = LogAnalyzer.summarize_file("app.log")
summary.by_level
#=> %{debug: 12, info: 840, warn: 31, error: 7}
{summary.first_at, summary.last_at, summary.invalid}
LogAnalyzer.Summary.top_errors(summary, 3)
#=> [{"Disk full", 4}, {"Payment timed out", 2}, ...]
```

Blank lines are skipped; lines that fail to parse are counted in `invalid`.

## Roadmap

- [x] Scaffold + log line parser with tests
- [x] Stream-based aggregation
- [ ] CLI flags
- [ ] Text and JSON reports
- [ ] Parallel processing + polish

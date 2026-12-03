defmodule LogAnalyzer.SummaryTest do
  use ExUnit.Case, async: true
  doctest LogAnalyzer.Summary
  doctest LogAnalyzer

  alias LogAnalyzer.Summary

  @lines [
    "2026-12-02T10:15:32Z [ERROR] Disk full",
    "2026-12-02T10:15:30Z [INFO] Server started",
    "",
    "garbage line",
    "2026-12-02T10:15:31Z warn slow query",
    "2026-12-02T10:15:35Z ERROR Disk full",
    "2026-12-02T10:15:33Z error Payment timed out",
    "2026-12-02T10:15:34Z [debug] cache miss",
    "2026-12-02T10:15:36Z [FATAL] unknown level"
  ]

  describe "LogAnalyzer.summarize_lines/1" do
    setup do
      %{summary: LogAnalyzer.summarize_lines(@lines)}
    end

    test "counts valid lines per level", %{summary: summary} do
      assert summary.total == 6
      assert summary.by_level == %{debug: 1, info: 1, warn: 1, error: 3}
    end

    test "counts invalid lines but skips blank ones", %{summary: summary} do
      assert summary.invalid == 2
    end

    test "tracks the time range regardless of line order", %{summary: summary} do
      assert summary.first_at == ~U[2026-12-02 10:15:30Z]
      assert summary.last_at == ~U[2026-12-02 10:15:35Z]
    end

    test "ranks repeated error messages", %{summary: summary} do
      assert Summary.top_errors(summary) == [{"Disk full", 2}, {"Payment timed out", 1}]
      assert Summary.top_errors(summary, 1) == [{"Disk full", 2}]
    end

    test "returns an empty summary for no lines" do
      assert LogAnalyzer.summarize_lines([]) == Summary.new()
    end

    test "works on a lazy stream" do
      summary =
        Stream.repeatedly(fn -> "2026-12-02T10:15:30Z INFO tick" end)
        |> Stream.take(10_000)
        |> LogAnalyzer.summarize_lines()

      assert summary.total == 10_000
      assert summary.by_level.info == 10_000
    end
  end

  describe "LogAnalyzer.summarize_file/1" do
    @tag :tmp_dir
    test "streams a file from disk", %{tmp_dir: tmp_dir} do
      path = Path.join(tmp_dir, "app.log")
      File.write!(path, Enum.join(@lines, "\n") <> "\n")

      assert LogAnalyzer.summarize_file(path) == LogAnalyzer.summarize_lines(@lines)
    end

    test "raises for a missing file" do
      assert_raise File.Error, fn -> LogAnalyzer.summarize_file("does/not/exist.log") end
    end
  end
end

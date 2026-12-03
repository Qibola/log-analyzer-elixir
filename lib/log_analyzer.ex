defmodule LogAnalyzer do
  @moduledoc """
  Summarizes large log files.

  Lines are parsed by `LogAnalyzer.Parser` into `LogAnalyzer.Entry` structs
  and folded into a `LogAnalyzer.Summary`.
  """

  alias LogAnalyzer.{Parser, Summary}

  @doc """
  Summarizes any enumerable of log lines, such as a list or a stream.

  Lines are processed lazily, one at a time.

  ## Examples

      iex> summary = LogAnalyzer.summarize_lines(["2026-12-02T10:15:30Z INFO up", "junk", ""])
      iex> {summary.total, summary.invalid}
      {1, 1}
  """
  @spec summarize_lines(Enumerable.t()) :: Summary.t()
  def summarize_lines(lines) do
    lines
    |> Stream.map(&Parser.parse_line/1)
    |> Enum.reduce(Summary.new(), &Summary.add(&2, &1))
  end

  @doc """
  Summarizes the log file at `path` by streaming it line by line, so files
  larger than memory can be read.

  Raises `File.Error` if the file cannot be opened.
  """
  @spec summarize_file(Path.t()) :: Summary.t()
  def summarize_file(path) do
    path
    |> File.stream!(:line)
    |> summarize_lines()
  end
end

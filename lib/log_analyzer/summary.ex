defmodule LogAnalyzer.Summary do
  @moduledoc """
  A running summary of parsed log lines.

  A summary is built one line at a time with `add/2`, so it can be folded
  over a lazy stream without holding the whole file in memory. Only counts,
  the first and last timestamps and the distinct error messages are kept.
  """

  alias LogAnalyzer.Entry

  defstruct total: 0,
            invalid: 0,
            by_level: %{debug: 0, info: 0, warn: 0, error: 0},
            first_at: nil,
            last_at: nil,
            error_messages: %{}

  @type t :: %__MODULE__{
          total: non_neg_integer(),
          invalid: non_neg_integer(),
          by_level: %{Entry.level() => non_neg_integer()},
          first_at: DateTime.t() | nil,
          last_at: DateTime.t() | nil,
          error_messages: %{String.t() => pos_integer()}
        }

  @doc """
  Returns an empty summary.
  """
  @spec new() :: t()
  def new, do: %__MODULE__{}

  @doc """
  Adds one parse result to the summary.

  Takes the result of `LogAnalyzer.Parser.parse_line/1`. Blank lines are
  ignored; other parse errors are counted as invalid lines.

  ## Examples

      iex> alias LogAnalyzer.{Parser, Summary}
      iex> summary = Summary.add(Summary.new(), Parser.parse_line("2026-12-02T10:15:30Z ERROR Disk full"))
      iex> {summary.total, summary.by_level.error, summary.error_messages}
      {1, 1, %{"Disk full" => 1}}
  """
  @spec add(t(), {:ok, Entry.t()} | {:error, atom()}) :: t()
  def add(summary, {:error, :blank}), do: summary

  def add(summary, {:error, _reason}), do: %{summary | invalid: summary.invalid + 1}

  def add(summary, {:ok, %Entry{} = entry}) do
    %{
      summary
      | total: summary.total + 1,
        by_level: Map.update!(summary.by_level, entry.level, &(&1 + 1)),
        first_at: earliest(summary.first_at, entry.timestamp),
        last_at: latest(summary.last_at, entry.timestamp),
        error_messages: count_error(summary.error_messages, entry)
    }
  end

  @doc """
  Returns the `limit` most frequent error messages as `{message, count}`
  pairs, most frequent first. Ties are ordered alphabetically.
  """
  @spec top_errors(t(), non_neg_integer()) :: [{String.t(), pos_integer()}]
  def top_errors(%__MODULE__{error_messages: messages}, limit \\ 5) do
    messages
    |> Enum.sort_by(fn {message, count} -> {-count, message} end)
    |> Enum.take(limit)
  end

  defp earliest(nil, timestamp), do: timestamp
  defp earliest(current, timestamp), do: Enum.min([current, timestamp], DateTime)

  defp latest(nil, timestamp), do: timestamp
  defp latest(current, timestamp), do: Enum.max([current, timestamp], DateTime)

  defp count_error(messages, %Entry{level: :error, message: message}),
    do: Map.update(messages, message, 1, &(&1 + 1))

  defp count_error(messages, _entry), do: messages
end

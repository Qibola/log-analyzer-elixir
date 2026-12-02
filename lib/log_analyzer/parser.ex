defmodule LogAnalyzer.Parser do
  @moduledoc """
  Parses log lines of the form

      2026-12-02T10:15:30Z [ERROR] Payment service timed out

  The level may appear with or without brackets and in any case.
  `WARNING` is accepted as `WARN`.
  """

  alias LogAnalyzer.Entry

  @levels %{
    "DEBUG" => :debug,
    "INFO" => :info,
    "WARN" => :warn,
    "WARNING" => :warn,
    "ERROR" => :error
  }

  @doc """
  Parses one log line into an `LogAnalyzer.Entry`.

  Returns `{:error, reason}` when the line is blank, the timestamp is not
  ISO 8601 with an offset, or the level is unknown.

  ## Examples

      iex> {:ok, entry} = LogAnalyzer.Parser.parse_line("2026-12-02T10:15:30Z [ERROR] Disk full")
      iex> {entry.level, entry.message}
      {:error, "Disk full"}

      iex> LogAnalyzer.Parser.parse_line("not a log line")
      {:error, :invalid_timestamp}
  """
  @spec parse_line(String.t()) ::
          {:ok, Entry.t()} | {:error, :blank | :invalid_timestamp | :invalid_level}
  def parse_line(line) when is_binary(line) do
    case line |> String.trim() |> String.split(" ", parts: 3, trim: true) do
      [] -> {:error, :blank}
      [timestamp, level | rest] -> build(timestamp, level, rest)
      [_timestamp] -> {:error, :invalid_level}
    end
  end

  defp build(timestamp, level, rest) do
    with {:ok, datetime} <- parse_timestamp(timestamp),
         {:ok, level} <- parse_level(level) do
      {:ok, %Entry{timestamp: datetime, level: level, message: message(rest)}}
    end
  end

  defp parse_timestamp(text) do
    case DateTime.from_iso8601(text) do
      {:ok, datetime, _offset} -> {:ok, datetime}
      {:error, _reason} -> {:error, :invalid_timestamp}
    end
  end

  defp parse_level("[" <> rest) do
    case String.split(rest, "]") do
      [level, ""] -> parse_level(level)
      _other -> {:error, :invalid_level}
    end
  end

  defp parse_level(text) do
    case Map.fetch(@levels, String.upcase(text)) do
      {:ok, level} -> {:ok, level}
      :error -> {:error, :invalid_level}
    end
  end

  defp message([]), do: ""
  defp message([text]), do: String.trim(text)
end

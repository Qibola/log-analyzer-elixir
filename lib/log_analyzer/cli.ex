defmodule LogAnalyzer.CLI do
  @moduledoc """
  Command-line entry point, built as an escript with `mix escript.build`.

      log_analyzer [--top N] FILE
      log_analyzer --help

  Argument parsing (`parse_args/1`) and running (`run/1`) are pure enough to
  test directly; only `main/1` prints and sets the exit status.
  """

  alias LogAnalyzer.Summary

  @default_top 5

  @usage """
  Usage: log_analyzer [options] FILE

  Summarizes a log file: lines per level, time range and the most
  frequent error messages.

  Options:
    -n, --top N    number of top error messages to show (default #{@default_top})
    -h, --help     show this help
  """

  @switches [top: :integer, help: :boolean]
  @aliases [n: :top, h: :help]

  @type options :: %{path: Path.t(), top: non_neg_integer()}

  @doc """
  Escript entry point. Prints the result of `run/1` and exits with status 1
  on errors.
  """
  @spec main([String.t()]) :: :ok | no_return()
  def main(argv) do
    case run(argv) do
      {:ok, output} ->
        IO.write(output)

      {:error, message} ->
        IO.write(:stderr, message)
        System.halt(1)
    end
  end

  @doc """
  Parses command-line arguments into options.

  ## Examples

      iex> LogAnalyzer.CLI.parse_args(["--top", "3", "app.log"])
      {:ok, %{path: "app.log", top: 3}}

      iex> LogAnalyzer.CLI.parse_args(["-h"])
      :help

      iex> LogAnalyzer.CLI.parse_args([])
      {:error, "expected exactly one FILE"}
  """
  @spec parse_args([String.t()]) :: {:ok, options()} | :help | {:error, String.t()}
  def parse_args(argv) do
    case OptionParser.parse(argv, strict: @switches, aliases: @aliases) do
      {opts, args, []} -> build_options(opts, args)
      {_opts, _args, [{flag, _value} | _]} -> {:error, "invalid option #{flag}"}
    end
  end

  defp build_options(opts, args) do
    top = Keyword.get(opts, :top, @default_top)

    cond do
      opts[:help] -> :help
      top < 0 -> {:error, "--top must be zero or more"}
      match?([_], args) -> {:ok, %{path: hd(args), top: top}}
      true -> {:error, "expected exactly one FILE"}
    end
  end

  @doc """
  Parses `argv`, summarizes the file and returns the text to print.

  Returns `{:error, message}` with the usage appended for bad arguments, or
  a short message when the file cannot be read.
  """
  @spec run([String.t()]) :: {:ok, String.t()} | {:error, String.t()}
  def run(argv) do
    case parse_args(argv) do
      {:ok, options} -> summarize(options)
      :help -> {:ok, @usage}
      {:error, reason} -> {:error, "error: #{reason}\n\n" <> @usage}
    end
  end

  defp summarize(%{path: path, top: top}) do
    summary = LogAnalyzer.summarize_file(path)
    {:ok, format(summary, top)}
  rescue
    error in File.Error -> {:error, "error: #{Exception.message(error)}\n"}
  end

  defp format(summary, top) do
    levels =
      for level <- [:debug, :info, :warn, :error],
          do: "  #{level}: #{summary.by_level[level]}\n"

    errors =
      for {message, count} <- Summary.top_errors(summary, top),
          do: "  #{count}  #{message}\n"

    IO.iodata_to_binary([
      "lines: #{summary.total} (#{summary.invalid} invalid)\n",
      "from: #{summary.first_at || "-"}\n",
      "to:   #{summary.last_at || "-"}\n",
      "levels:\n",
      levels,
      "top errors:\n",
      if(errors == [], do: "  none\n", else: errors)
    ])
  end
end

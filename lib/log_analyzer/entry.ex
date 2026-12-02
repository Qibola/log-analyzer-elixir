defmodule LogAnalyzer.Entry do
  @moduledoc """
  One parsed log line: when it happened, how severe it was, and what it said.
  """

  @enforce_keys [:timestamp, :level, :message]
  defstruct [:timestamp, :level, :message]

  @type level :: :debug | :info | :warn | :error

  @type t :: %__MODULE__{
          timestamp: DateTime.t(),
          level: level(),
          message: String.t()
        }
end

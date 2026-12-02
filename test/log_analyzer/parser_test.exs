defmodule LogAnalyzer.ParserTest do
  use ExUnit.Case, async: true
  doctest LogAnalyzer.Parser

  alias LogAnalyzer.{Entry, Parser}

  describe "parse_line/1" do
    test "parses a bracketed level" do
      assert {:ok, %Entry{} = entry} =
               Parser.parse_line("2026-12-02T10:15:30Z [INFO] Server started on port 4000")

      assert entry.timestamp == ~U[2026-12-02 10:15:30Z]
      assert entry.level == :info
      assert entry.message == "Server started on port 4000"
    end

    test "parses a bare, lowercase level" do
      assert {:ok, %Entry{level: :debug, message: "cache miss"}} =
               Parser.parse_line("2026-12-02T10:15:30Z debug cache miss")
    end

    test "treats WARNING as :warn" do
      assert {:ok, %Entry{level: :warn}} =
               Parser.parse_line("2026-12-02T10:15:30Z [WARNING] slow query")
    end

    test "converts timestamps with an offset to UTC" do
      assert {:ok, entry} = Parser.parse_line("2026-12-02T12:15:30+02:00 ERROR boom")
      assert entry.timestamp == ~U[2026-12-02 10:15:30Z]
    end

    test "ignores surrounding whitespace and a trailing newline" do
      assert {:ok, %Entry{message: "done"}} =
               Parser.parse_line("  2026-12-02T10:15:30Z INFO done\n")
    end

    test "allows an empty message" do
      assert {:ok, %Entry{level: :error, message: ""}} =
               Parser.parse_line("2026-12-02T10:15:30Z [ERROR]")
    end

    test "rejects blank lines" do
      assert Parser.parse_line("") == {:error, :blank}
      assert Parser.parse_line("   \n") == {:error, :blank}
    end

    test "rejects a bad timestamp" do
      assert Parser.parse_line("yesterday [INFO] hi") == {:error, :invalid_timestamp}

      assert Parser.parse_line("2026-12-02T10:15:30 [INFO] no offset") ==
               {:error, :invalid_timestamp}
    end

    test "rejects an unknown or malformed level" do
      assert Parser.parse_line("2026-12-02T10:15:30Z [FATAL] hi") == {:error, :invalid_level}
      assert Parser.parse_line("2026-12-02T10:15:30Z [INFO hi") == {:error, :invalid_level}
      assert Parser.parse_line("2026-12-02T10:15:30Z") == {:error, :invalid_level}
    end
  end
end

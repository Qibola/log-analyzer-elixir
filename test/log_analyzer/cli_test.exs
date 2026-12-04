defmodule LogAnalyzer.CLITest do
  use ExUnit.Case, async: true
  doctest LogAnalyzer.CLI

  alias LogAnalyzer.CLI

  @moduletag :tmp_dir

  describe "parse_args/1" do
    test "defaults --top to 5" do
      assert CLI.parse_args(["app.log"]) == {:ok, %{path: "app.log", top: 5}}
    end

    test "accepts -n as an alias for --top, before or after the file" do
      assert CLI.parse_args(["app.log", "-n", "2"]) == {:ok, %{path: "app.log", top: 2}}
    end

    test "help wins over other arguments" do
      assert CLI.parse_args(["--help", "a.log", "b.log"]) == :help
    end

    test "rejects unknown options and bad values" do
      assert CLI.parse_args(["--verbose", "a.log"]) == {:error, "invalid option --verbose"}
      assert CLI.parse_args(["--top", "many", "a.log"]) == {:error, "invalid option --top"}
      assert CLI.parse_args(["--top", "-1", "a.log"]) == {:error, "--top must be zero or more"}
    end

    test "requires exactly one file" do
      assert CLI.parse_args(["a.log", "b.log"]) == {:error, "expected exactly one FILE"}
    end
  end

  describe "run/1" do
    test "summarizes a file", %{tmp_dir: dir} do
      path = Path.join(dir, "app.log")

      File.write!(path, """
      2026-12-02T10:15:30Z [INFO] Server started
      2026-12-02T10:15:31Z [ERROR] Disk full
      2026-12-02T10:15:32Z [ERROR] Disk full
      2026-12-02T10:15:33Z [ERROR] Payment timed out
      garbage
      """)

      assert {:ok, output} = CLI.run(["--top", "1", path])
      assert output =~ "lines: 4 (1 invalid)"
      assert output =~ "from: 2026-12-02 10:15:30Z"
      assert output =~ "  error: 3"
      assert output =~ "  2  Disk full"
      refute output =~ "Payment timed out"
    end

    test "says none when there are no errors", %{tmp_dir: dir} do
      path = Path.join(dir, "empty.log")
      File.write!(path, "")

      assert {:ok, output} = CLI.run([path])
      assert output =~ "from: -"
      assert output =~ "top errors:\n  none\n"
    end

    test "reports a missing file without raising", %{tmp_dir: dir} do
      assert {:error, message} = CLI.run([Path.join(dir, "missing.log")])
      assert message =~ "could not stream"
    end

    test "appends usage to argument errors" do
      assert {:error, message} = CLI.run([])
      assert message =~ "error: expected exactly one FILE"
      assert message =~ "Usage: log_analyzer"
    end
  end
end

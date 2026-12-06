defmodule Mix.Tasks.Dependents.Tree do
  @moduledoc """
  Prints a dependents tree across local Elixir projects.
  """

  use Mix.Task
  use PersistConfig

  alias Dependents.Tree
  alias IO.ANSI.Table

  @shortdoc "Prints a dependents tree across local Elixir projects"
  @table_spec get_env(:table_spec)
  # Evaluates `runtime.exs` without booting the app.
  @requirements ["app.config"]

  @impl Mix.Task
  @spec run([String.t() | Path.t()]) :: :ok
  def run(["--all"]) do
    write_table(:all)
  end

  def run([<<first::utf8, _rest::binary>> = path]) when first == ?. do
    Path.expand(path, System.get_env("user_dir")) |> maybe_write_table()
  end

  def run([]) do
    run(["."])
  end

  def run([path]) do
    case Path.type(path) == :relative and Path.basename(path) == path do
      # A simple basename like "map_sorter" but not "." or "..".
      true -> Tree.projects_dir() |> Path.join(path) |> dbg()
      # Like "../log_reset", "~/<...>" or an absolute directory.
      _else -> Path.expand(path, System.get_env("user_dir")) |> dbg()
    end
    |> maybe_write_table()
  end

  def run(args) do
    IO.puts("#{inspect(args)}: incorrect arguments.")
  end

  ## Private functions

  @spec maybe_write_table(Path.t()) :: :ok
  defp maybe_write_table(abs_dir) do
    case Tree.local_dir_apps()[abs_dir] do
      app when is_binary(app) -> String.to_atom(app) |> write_table()
      nil -> IO.puts("#{inspect(abs_dir)} not a project root.")
    end
  end

  @dialyzer {:nowarn_function, [write_table: 1]}
  @spec write_table(:all | Tree.app()) :: :ok
  defp write_table(app), do: Table.write(@table_spec, Tree.to_maps(app))
end

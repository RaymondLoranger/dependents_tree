defmodule Mix.Tasks.Dependents.Tree do
  @moduledoc """
  Prints a dependents tree across local Elixir projects.

      $ dt [--all | <path>]

  ## Command line options

    * `--all` - will print the dependents tree of _all_ local Elixir projects.


    * a project root basename - will print the dependents tree only for the
      dependents (direct and _indirect_) of that project.


    * an absolute or relative path - will print the dependents tree only for the
      dependents of the project at that path. The default is the current working
      directory, which is assumed to be a project root.

  ## Examples

  Print the dependents tree of all local Elixir projects:

      $ dt --all

  Print the dependents tree for project root `map_sorter`:

      $ dt map_sorter

  Print the dependents tree of the current project:

      $ dt
      $ dt .

  Print the dependents tree of the project at the given path:

      $ dt ../log_reset
      $ dt ~/Documents/ex_dev/projects/log_reset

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
      true -> Tree.projects_dir() |> Path.join(path)
      # Like "../log_reset", "~/<...>" or an absolute directory.
      _else -> Path.expand(path, System.get_env("user_dir"))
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
      app when is_binary(app) -> write_table(app)
      nil -> IO.puts("#{inspect(abs_dir)} not a project root.")
    end
  end

  @dialyzer {:nowarn_function, [write_table: 1]}
  @spec write_table(:all | Tree.app()) :: :ok
  defp write_table(app), do: Table.write(@table_spec, Tree.to_maps(app))
end

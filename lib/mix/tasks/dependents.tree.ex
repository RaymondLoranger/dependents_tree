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

  @impl Mix.Task
  @spec run([String.t() | Path.t()]) :: :ok
  def run(["--all"]) do
    # Evaluates `runtime.exs` without booting the app.
    Mix.Task.run("app.config")
    write_table(:all)
  end

  def run([<<first::utf8, _rest::binary>> = path]) when first == ?. do
    Mix.Task.run("app.config")
    Path.expand(path) |> maybe_write_table()
  end

  def run([path]) do
    Mix.Task.run("app.config")

    case Path.type(path) == :relative and Path.basename(path) == path do
      true -> Tree.projects_dir() |> Path.join(path)
      _else -> Path.expand(path)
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

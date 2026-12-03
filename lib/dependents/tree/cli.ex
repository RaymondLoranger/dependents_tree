defmodule Dependents.Tree.CLI do
  @moduledoc """
  Parses the command line and prints a `Dependents.Tree` table.

  ##### Reference https://dev.to/paulasantamaria/command-line-interfaces-structure-syntax-2533
  """

  use PersistConfig

  alias Dependents.Tree.Help
  alias Dependents.Tree
  alias IO.ANSI.Table

  @options get_env(:parsing_options)
  @table_spec get_env(:table_spec)

  @doc """
  Parses the command line and prints a `Dependents.Tree` table.

  The dependencies (deps) of an app are specified in the `mix.exs` file.\s\s
  The _dependents_ (or _dependants_) of an app are those apps using it as a
  dependency.

  `argv` can be "-h" or "--help", which prints info on the command's usage and
  syntax. Otherwise it is an apps's directory, to list all direct and indirect
  _dependents_ of that app.

  To list the dependents of all apps, specify switch `--all`.

  ## Parameters

    - `argv` - command line arguments (list)

  ## Switches

    - `-h` or `--help` - for help
    - `-a` or `--all`  - to list the dependents of all apps
  """
  @spec main(OptionParser.argv()) :: :ok
  def main(argv) do
    case OptionParser.parse(argv, @options) do
      {[all: true], [], []} -> Table.write(@table_spec, Tree.to_maps(:*))
      {[help: true], [], []} -> Help.show_help()
      {[], [dir], []} -> maybe_write_table(dir)
      {[], [], []} -> maybe_write_table(".")
      _else -> Help.show_help()
    end
  end

  ## Private functions

  @spec maybe_write_table(Path.t()) :: :ok
  defp maybe_write_table(dir) when is_binary(dir) do
    abs_dir = Path.expand(dir)

    case Tree.local_dir_apps()[abs_dir] do
      app when is_binary(app) ->
        app = String.to_atom(app)
        Table.write(@table_spec, Tree.to_maps(app))

      nil ->
        IO.puts("#{inspect(abs_dir)} not a project root.")
    end
  end
end

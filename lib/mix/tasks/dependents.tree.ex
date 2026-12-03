defmodule Mix.Tasks.Dependents.Tree do
  use Mix.Task

  alias Dependents.Tree
  alias Dependents.Tree.Digraph

  @shortdoc "Generates a dependents tree across local Elixir projects"

  @impl Mix.Task
  def run(args) do
    # Loads config.exs and evaluates runtime.exs without booting the app.
    Mix.Task.run("app.config")

    # Parse args (e.g., target directory) and call your inspector
    IO.inspect(args, label: "Dependents.Tree args")
    # Your existing Mix.Project.in_project/3 code works directly here!
    tree = Tree.new()
    digraph = Digraph.from_tree(tree)
    ranks = Digraph.ranks(digraph)
    maps = Tree.to_maps(tree, ranks)
    table_spec = Tree.table_spec()
    IO.ANSI.Table.write(table_spec, maps)
  end
end

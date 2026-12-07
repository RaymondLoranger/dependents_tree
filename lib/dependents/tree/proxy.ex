defmodule Dependents.Tree.Proxy do
  @moduledoc """
  Creates a dependents tree of all local apps.
  Also converts a dependents tree into table maps.
  """

  alias Dependents.Tree.DotGraph
  alias Dependents.Tree

  @doc """
  Creates a dependents tree of all local apps.

  ## Examples

      iex> alias Dependents.Tree.Proxy
      iex> tree = Proxy.new()
      iex> %{
      ...>   "log_reset" => [dependency_count1 | dependents1],
      ...>   "io_ansi_table" => [dependency_count2 | dependents2]
      ...> } = tree
      iex> Enum.all?(dependents1, &is_binary/1) and
      ...>   Enum.all?(dependents2, &is_binary/1) and
      ...>   is_integer(dependency_count1) and is_integer(dependency_count2)
      true
  """
  @spec new :: Tree.t()
  def new do
    # When passed `true`, prevents the following potential warning:
    # redefining module <...>.MixProject (current version defined in memory)
    ign_conflict = &Code.put_compiler_option(:ignore_module_conflict, &1)

    local_app_dirs = Tree.local_app_dirs()
    local_apps = Tree.local_apps()

    local_app_dirs
    |> tap(fn _ -> ign_conflict.(true) end)
    |> Enum.map(&DotGraph.to_tree(&1, local_apps))

    # Cannot run `DotGraph.to_tree/2` in parallel as it causes many errors:
    # cannot define module <...>.MixProject as it is currently being defined
    # |> Enum.map(&Task.async(DotGraph, :to_tree, [&1, local_apps]))
    # |> Enum.map(&Task.await/1)

    |> tap(fn _ -> ign_conflict.(false) end)
    |> Enum.reduce(%{}, fn tree, acc_tree ->
      # For a given `app`, accumulate the list of its dependents...
      Map.merge(acc_tree, tree, fn _app, dependents, [dependent] ->
        [dependent | dependents]
      end)
    end)
    # Sorting places the dependency count as the first element...
    |> Map.new(fn {app, dependents} -> {app, Enum.sort(dependents)} end)
  end

  @doc """
  Converts a dependents tree into table maps.

  ## Examples

      iex> alias Dependents.Tree.Proxy
      iex> tree = %{
      ...>   "io_ansi_table" => [3, "github_issues", "noaa_observations"],
      ...>   "map_sorter" => [4, "io_ansi_table"]
      ...> }
      iex> app_orders = %{"io_ansi_table" => 123, "map_sorter" => 321}
      iex> table_maps = Proxy.to_maps(tree, app_orders)
      iex> [
      ...>   %{
      ...>     order: 123,
      ...>     chunk: 1,
      ...>     version: ver_io_ansi_table,
      ...>     hex: "Y",
      ...>     app: "io_ansi_table",
      ...>     dependencies: 3,
      ...>     dependents: 2,
      ...>     dependent_1: "github_issues",
      ...>     dependent_2: "noaa_observations",
      ...>     dependent_3: nil,
      ...>     dependent_4: nil
      ...>   },
      ...>   %{
      ...>     order: 321,
      ...>     chunk: 1,
      ...>     version: ver_map_sorter,
      ...>     hex: "Y",
      ...>     app: "map_sorter",
      ...>     dependencies: 4,
      ...>     dependents: 1,
      ...>     dependent_1: "io_ansi_table",
      ...>     dependent_2: nil,
      ...>     dependent_3: nil,
      ...>     dependent_4: nil
      ...>   }
      ...> ] = table_maps
      iex> is_binary(ver_io_ansi_table) and is_binary(ver_map_sorter)
      true
  """
  @spec to_maps(Tree.t(), Tree.app_orders()) :: [Tree.table_map()]
  def to_maps(tree, app_orders) do
    for {app, [dependency_count | dependents]} <- tree,
        indexed_chunks = chunk_dependents(dependents) |> Enum.with_index(1),
        {[dependent_1, dependent_2, dependent_3, dependent_4], index} <-
          indexed_chunks do
      local_app_dir = Tree.local_app_dirs()[app]
      mix_text = mix_text(local_app_dir)

      _table_map = %{
        order: app_orders[app],
        chunk: index,
        version: version(mix_text) |> zap_duplicate(index),
        hex: hex?(mix_text) |> zap_duplicate(index),
        dependencies: zap_duplicate(dependency_count, index),
        dependents: length(dependents) |> zap_duplicate(index),
        app: zap_duplicate(app, index),
        dependent_1: dependent_1,
        dependent_2: dependent_2,
        dependent_3: dependent_3,
        dependent_4: dependent_4
      }
    end
  end

  ## Private functions

  @spec version(String.t()) :: String.t()
  defp version(text) do
    case Regex.run(~r|version: "(\d+)\.(\d+)\.(\d+)"|, text) do
      [_, major, minor, patch] -> "#{major}.#{minor}.#{patch}"
      nil -> "?.?.?"
    end
  end

  @spec hex?(String.t()) :: boolean
  defp hex?(text) do
    !!Regex.run(~r/package: /, text)
  end

  @spec mix_text(Path.t()) :: String.t()
  defp mix_text(abs_project_dir) do
    Path.join(abs_project_dir, "mix.exs") |> File.read!()
  end

  @spec chunk_dependents([Tree.dependent()]) :: [[Tree.dependent() | nil]]
  defp chunk_dependents([]), do: [[nil, nil, nil, nil]]

  defp chunk_dependents(dependents),
    do: Enum.chunk_every(dependents, 4, 4, [nil, nil, nil])

  @spec zap_duplicate(any, pos_integer) :: any | nil
  defp zap_duplicate(true, index) do
    zap_duplicate("Y", index)
  end

  defp zap_duplicate(false, index) do
    zap_duplicate("n", index)
  end

  defp zap_duplicate(value, index) do
    if index == 1, do: value, else: nil
  end
end

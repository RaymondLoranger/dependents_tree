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
      ...>   "log_reset" => [dependencies1 | dependents1],
      ...>   "io_ansi_table" => [dependencies2 | dependents2]
      ...> } = tree
      iex> Enum.all?(dependents1, &is_binary/1) and
      ...>   Enum.all?(dependents2, &is_binary/1) and
      ...>   is_integer(dependencies1) and is_integer(dependencies2)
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
      Map.merge(acc_tree, tree, fn _app, deps, [dep] -> [dep | deps] end)
    end)
    # Sorting places the dependency count as the first element...
    |> Map.new(fn {app, deps} -> {app, Enum.sort(deps)} end)
  end

  @doc """
  Converts a dependents tree into table maps.

  ## Examples

      iex> alias Dependents.Tree.Proxy
      iex> tree = %{
      ...>   "io_ansi_table" => [3, "github_issues", "noaa_observations"],
      ...>   "map_sorter" => [4, "io_ansi_table"]
      ...> }
      iex> app_ranks = %{"io_ansi_table" => 123, "map_sorter" => 321}
      iex> table_maps = Proxy.to_maps(tree, app_ranks)
      iex> [
      ...>   %{
      ...>     chunk: 1,
      ...>     hex: "Y",
      ...>     deps: 2,
      ...>     app: "io_ansi_table",
      ...>     ver: ver_io_ansi_table,
      ...>     dcys: 3,
      ...>     dependent_1: "github_issues",
      ...>     dependent_2: "noaa_observations",
      ...>     dependent_3: nil,
      ...>     dependent_4: nil,
      ...>     rank: 123
      ...>   },
      ...>   %{
      ...>     chunk: 1,
      ...>     hex: "Y",
      ...>     deps: 1,
      ...>     app: "map_sorter",
      ...>     ver: ver_map_sorter,
      ...>     dcys: 4,
      ...>     dependent_1: "io_ansi_table",
      ...>     dependent_2: nil,
      ...>     dependent_3: nil,
      ...>     dependent_4: nil,
      ...>     rank: 321
      ...>   }
      ...> ] = table_maps
      iex> is_binary(ver_io_ansi_table) and is_binary(ver_map_sorter)
      true
  """
  @spec to_maps(Tree.t(), Tree.ranks()) :: [Tree.table_map()]
  def to_maps(tree, ranks) do
    for {app, [dcys | deps]} <- tree,
        indexed_chunks = chunk_deps(deps) |> Enum.with_index(1),
        {[dep1, dep2, dep3, dep4], index} <- indexed_chunks do
      local_app_dir = Tree.local_app_dirs()[app]
      mix_text = mix_text(local_app_dir)

      _table_map = %{
        rank: ranks[app],
        chunk: index,
        ver: ver(mix_text) |> zap_dup(index),
        hex: hex?(mix_text) |> zap_dup(index),
        dcys: zap_dup(dcys, index),
        deps: length(deps) |> zap_dup(index),
        app: zap_dup(app, index),
        dependent_1: dep1,
        dependent_2: dep2,
        dependent_3: dep3,
        dependent_4: dep4
      }
    end
  end

  ## Private functions

  @spec ver(String.t()) :: String.t()
  defp ver(text) do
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
  def mix_text(abs_project_dir) do
    Path.join(abs_project_dir, "mix.exs") |> File.read!()
  end

  @spec chunk_deps([Tree.dep()]) :: [[Tree.dep() | nil]]
  defp chunk_deps([]), do: [[nil, nil, nil, nil]]
  defp chunk_deps(deps), do: Enum.chunk_every(deps, 4, 4, [nil, nil, nil])

  @spec zap_dup(any, pos_integer) :: any | nil
  defp zap_dup(true, index) do
    zap_dup("Y", index)
  end

  defp zap_dup(false, index) do
    zap_dup("n", index)
  end

  defp zap_dup(value, index) do
    if index == 1, do: value, else: nil
  end
end

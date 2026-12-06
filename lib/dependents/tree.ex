defmodule Dependents.Tree do
  @moduledoc """
  Converts the dependents tree of one or all apps into a list of table maps.

  The dependencies (deps) of an app are specified in the `mix.exs` file.\s\s
  The _dependents_ (or _dependants_) of an app are those apps using it as a
  dependency.
  """

  use PersistConfig

  @table_spec get_env(:table_spec)

  alias __MODULE__.{Digraph, Proxy}

  @typedoc "Local app"
  @type app :: String.t()
  @typedoc "Number of local dependencies"
  @type dependency_count :: non_neg_integer
  @typedoc "Local dependent"
  @type dependent :: String.t()
  @typedoc "Number of local dependents"
  @type dependent_count :: non_neg_integer
  @typedoc "Topological order"
  @type order :: pos_integer
  @typedoc "Map pairing an app to its topological order"
  @type app_orders :: %{app => order}
  @typedoc "Map pairing local apps to local dependents"
  @type t :: %{app => [dependency_count | dependent]}
  @typedoc "Table map for printing a dependents tree"
  @type table_map :: %{
          order: order,
          chunk: pos_integer,
          version: String.t() | nil,
          hex: String.t() | nil,
          app: app | nil,
          dependencies: dependency_count | nil,
          dependents: dependent_count | nil,
          dependent_1: dependent | nil,
          dependent_2: dependent | nil,
          dependent_3: dependent | nil,
          dependent_4: dependent | nil
        }

  @doc """
  Converts the dependents tree of one or all apps into a list of table maps.
  """
  @spec to_maps(:all | app) :: [table_map]
  def to_maps(:all) do
    tree = new()
    digraph = Digraph.from_tree(tree)
    ranks = Digraph.app_orders(digraph)
    to_maps(tree, ranks)
  end

  def to_maps(app) when is_binary(app) do
    tree = new()
    digraph = Digraph.from_tree(tree)
    ranks = Digraph.app_orders(digraph)
    deps = Digraph.dependents(digraph, app)
    Map.take(tree, [app | deps]) |> to_maps(ranks)
  end

  @spec new :: t
  defdelegate new, to: Proxy

  @spec to_maps(t, app_orders) :: [table_map]
  defdelegate to_maps(tree, app_orders), to: Proxy

  @doc """
  Returns the _projects directory_ as set by environment variable `PROJEX_DIR`.
  """
  @spec projects_dir :: Path.t()
  def projects_dir, do: get_env(:projects_dir)

  @doc """
  Returns a map pairing an application name (string) to its project root.
  """
  @spec local_app_dirs :: %{String.t() => Path.t()}
  def local_app_dirs, do: get_env(:local_app_dirs)

  @doc """
  Returns a list of all local application names (strings).
  """
  @spec local_apps :: [String.t()]
  def local_apps, do: get_env(:local_apps)

  @doc """
  Returns a map pairing a project root to its application name (string).
  """
  @spec local_dir_apps :: %{Path.t() => String.t()}
  def local_dir_apps, do: get_env(:local_dir_apps)

  @doc """
  Returns the configured table spec for testing convenience.
  """
  def table_spec, do: @table_spec
end

defmodule Dependents.Tree.DotGraph do
  @moduledoc """
  Converts a DOT dependency graph into a `Dependents.Tree`.
  """

  alias Dependents.Tree

  @cwd File.cwd!()

  @doc """
  Captures and returns the IO produced by `fun`.

  ## Examples

      iex> alias Dependents.Tree.DotGraph
      iex> fun = fn -> IO.write("Hello, World!") end
      iex> DotGraph.capture_io(fun)
      "Hello, World!"
  """
  @spec capture_io((-> any)) :: String.t()
  def capture_io(fun) when is_function(fun, 0) do
    # Replace group leader to capture IO...
    current_leader = Process.group_leader()
    {:ok, io} = StringIO.open("")
    Process.group_leader(self(), io)

    try do
      fun.()
    after
      # Restore group leader...
      Process.group_leader(self(), current_leader)
    end

    {_input, output} = StringIO.contents(io)
    StringIO.close(io)
    output
  end

  @doc """
  Produces a DOT dependency graph for the given `app_dir`.

  ## Examples

      iex> alias Dependents.Tree.DotGraph
      iex> cwd = File.cwd!()
      iex> output = DotGraph.deps_tree(cwd)
      iex> String.slice(output, 0, 27)
      ~s/digraph "dependency tree" {/
  """
  @spec deps_tree(Path.t()) :: String.t()
  def deps_tree(_app_dir = @cwd) do
    capture_io(fn ->
      Mix.Task.rerun("deps.tree", ["--format", "dot", "--output", "-"])
    end)
  end

  def deps_tree(app_dir) when is_binary(app_dir) do
    # Ensure the Mix app is started before calling its functions.
    Mix.start()

    # Unique atom avoids module redefinition warnings across projects...
    app_module = :"Project_#{:erlang.phash2(app_dir)}"

    Mix.Project.in_project(app_module, app_dir, fn _mix_project_module ->
      capture_io(fn ->
        Mix.Task.rerun("deps.tree", ["--format", "dot", "--output", "-"])
      end)
    end)
  end

  @doc ~S"""
  Returns the `Dependents.Tree` of the given `local_app_dir_entry` and
  `local_apps`.

  A DOT graph line maps an app to a dependency. For example:

  ```
  digraph "dependency tree" {
    "noaa_observations"
    "noaa_observations" -> "ex_doc" [label="~> 0.22"]
    "ex_doc" -> "earmark_parser" [label="~> 1.4.44"]
    "noaa_observations" -> "io_ansi_table" [label="~> 1.0"]
    "noaa_observations" -> "log_reset" [label="~> 0.1"]
    "noaa_observations" -> "persist_config" [label="~> 0.4"]
  }
  ```

  Converted into a `Dependents.Tree`, the above 6 lines become:

  ```
  %{
    # Number of local dependencies...
    noaa_observations: [3],
    log_reset: [:noaa_observations],
    io_ansi_table: [:noaa_observations],
    persist_config: [:noaa_observations]
  }
  ```

  ## Examples

      iex> alias Dependents.Tree.DotGraph
      iex> dir = "c:/Users/Ray/Documents/ex_dev/projects/noaa_observations"
      iex> app = "noaa_observations"
      iex> apps = ["io_ansi_table", "log_reset", "persist_config", app]
      iex> DotGraph.to_tree({app, dir}, apps)
      %{
        noaa_observations: [3],
        log_reset: [:noaa_observations],
        io_ansi_table: [:noaa_observations],
        persist_config: [:noaa_observations]
      }
  """
  @spec to_tree({String.t(), Path.t()}, [String.t()]) :: Tree.t()
  def to_tree({local_app, app_dir} = _local_app_dir_entry, [_ | _] = local_apps)
      when is_binary(local_app) and is_binary(app_dir) do
    {:ok, io} = deps_tree(app_dir) |> StringIO.open()

    tree =
      for line <- IO.stream(io, :line), into: %{} do
        # `Regex.run/3` returns all captures or nil if no match occurred.
        with [_, app, dep] <- Regex.run(~r/^  "(\w+)" -> "(\w+)" .+$/, line),
             # Must be the `local app`.
             true <- app == local_app,
             # Must be a local dep.
             true <- dep in local_apps do
          {String.to_atom(dep), [String.to_atom(app)]}
        else
          # Will become a single map entry (key-value pair).
          _non_matched -> {String.to_atom(local_app), nil}
        end
      end

    # Replace `nil` with [number of local dependencies for `local_app`]...
    Map.put(tree, String.to_atom(local_app), [map_size(tree) - 1])
  end
end

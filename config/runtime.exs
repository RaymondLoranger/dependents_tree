import Config

defmodule ProjectFinder do
  alias Dependents.Tree

  @spec local_app(Path.t()) :: Tree.app() | nil
  def local_app(abs_mix_exs_path) do
    case Regex.run(~r/app: :(\w+)/, File.read!(abs_mix_exs_path)) do
      [_, local_app] -> local_app
      nil -> nil
    end
  end

  @spec app_dir_entry(Path.t()) :: {Tree.app() | nil, Path.t() | nil}
  def app_dir_entry(abs_mix_exs_path) do
    # `Regex.run/3` returns all captures or nil if no match occurred.
    case Regex.run(~r|^(.+/\w+)/mix.exs$|, abs_mix_exs_path) do
      [_, abs_project_dir] -> {local_app(abs_mix_exs_path), abs_project_dir}
      # The basename may contain spaces or dots (not \w).
      nil -> {nil, nil}
    end
  end
end

projects_dir = System.get_env("PROJEX_DIR") |> Path.expand()
abs_mix_exs_paths = Path.wildcard("#{projects_dir}/*/mix.exs")
app_dir_entries = Enum.map(abs_mix_exs_paths, &ProjectFinder.app_dir_entry/1)
local_app_dirs = Map.new(app_dir_entries) |> Map.delete(nil)
local_apps = Map.keys(local_app_dirs)
local_dir_apps = Map.new(local_app_dirs, fn {k, v} -> {v, k} end)

config :dependents_tree, projects_dir: projects_dir
config :dependents_tree, local_app_dirs: local_app_dirs
config :dependents_tree, local_apps: local_apps
config :dependents_tree, local_dir_apps: local_dir_apps

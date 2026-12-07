defmodule Dependents.TreeTest do
  use ExUnit.Case, async: true

  alias Dependents.Tree

  @tests [projects_dir: 0, local_app_dirs: 0, local_apps: 0, local_dir_apps: 0]

  doctest Tree, except: @tests

  if Tree.projects_dir() =~ "Ray/Documents/ex_dev/projects" do
    doctest Tree, @tests
  end
end

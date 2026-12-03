defmodule Dependents.Tree.DotGraphTest do
  # `async: true` would cause the `to_tree/2` doctest to fail.
  use ExUnit.Case, async: false

  alias Dependents.Tree.DotGraph
  alias Dependents.Tree

  doctest DotGraph, except: [to_tree: 2]

  if Tree.projects_dir() =~ "Ray/Documents/ex_dev/projects" do
    doctest DotGraph, only: [to_tree: 2]
  end
end

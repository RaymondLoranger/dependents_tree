defmodule Dependents.Tree.ProxyTest do
  use ExUnit.Case, async: true

  alias Dependents.Tree.Proxy
  alias Dependents.Tree

  doctest Proxy, except: [new: 0, to_maps: 2]

  if Tree.projects_dir() =~ "Ray/Documents/ex_dev/projects" do
    doctest Proxy, only: [new: 0, to_maps: 2]
  end
end

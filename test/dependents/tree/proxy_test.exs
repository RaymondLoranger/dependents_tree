defmodule Dependents.Tree.ProxyTest do
  use ExUnit.Case, async: true

  alias Dependents.Tree
  alias Dependents.Tree.Proxy

  doctest Proxy, except: [new: 0]

  if Tree.projects_dir() =~ "ex_dev/projects" do
    doctest Proxy, only: [new: 0]
  end
end

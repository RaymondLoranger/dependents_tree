import Config

alias IO.ANSI.Table.Spec

headers = [
  :order,
  :chunk,
  :version,
  :hex,
  :app,
  :dependencies,
  :dependents,
  :dependent_1,
  :dependent_2,
  :dependent_3,
  :dependent_4
]

options = [
  align_specs: [
    right: :order,
    center: :chunk,
    center: :hex,
    right: :dependencies,
    right: :dependents
  ],
  bell: false,
  count: 999,
  header_fixes: %{"Hex" => "Hex?", "App" => "Application"},
  sort_specs: [:order, :chunk],
  margins: [top: 0, bottom: 0, left: 0],
  style: :plain
]

config :dependents_tree,
  table_spec: Spec.new(headers, options) |> Spec.expand()

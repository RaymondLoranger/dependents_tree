# Dependents Tree

Writes a list of local apps to `:stdio` after ordering them topologically.

These local apps should be under some _projects directory_
and environment variable `PROJEX_DIR` should be set to it.
Does not support umbrella projects.

The dependencies (deps) of an app are specified in the `mix.exs` file.
The _dependents_ (or _dependants_) of an app are those apps using it as a
dependency.

Allows to update interdependent local apps in topological order.
In other words, when one app changes, this identifies which dependent apps
become outdated (directly or _indirectly_) and determines the required update
sequence to bring everything up to date.

## Installation

Clone `Dependents Tree` and then compile and archive it:

```
git clone https://github.com/RaymondLoranger/dependents_tree
cd dependents_tree
mix deps.get
mix compile
mix archive.install
```

Create the following `dt.bat` (on Windows) and place it in a folder listed
in your system's PATH:

```
@echo off
@rem "setlocal" to scope environment variable to this single run.
setlocal
set "user_dir=%CD%"
set "dt_dir=%PROJEX_DIR%\dependents_tree"
pushd "%dt_dir%"
mix dependents.tree %*
popd
endlocal
```

Or on Unix/macOS, create the following `dt` file:

```
#!/usr/bin/env bash
(
  export user_dir="$PWD"
  cd "$PROJEX_DIR/dependents_tree" || exit 1
  mix dependents.tree "$@"
)
```

You can now run the application from any folder like so:

  - `dt --all` # to print all local apps topologically sorted
  - `dt log_reset` # to print the dependents of app `log_reset`

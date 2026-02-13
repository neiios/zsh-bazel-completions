# Bazel tab-completion plugin for ZSH
# Provides //package path completion based on workspace directory structure.

__bazel_find_workspace_root() {
  local dir="$1"
  while [[ "$dir" != "/" ]]; do
    for marker in MODULE.bazel WORKSPACE.bazel WORKSPACE; do
      [[ -f "$dir/$marker" ]] && { echo "$dir"; return 0; }
    done
    dir="${dir:h}"
  done
  return 1
}

__bazel_get_workspace_root() {
  # Cache per workspace: reset when PWD leaves the cached root.
  if [[ -n "$__BAZEL_WORKSPACE_ROOT" ]] && [[ "$PWD" == "$__BAZEL_WORKSPACE_ROOT"* ]]; then
    echo "$__BAZEL_WORKSPACE_ROOT"
    return 0
  fi
  __BAZEL_WORKSPACE_ROOT="$(__bazel_find_workspace_root "$PWD")" || return 1
  echo "$__BAZEL_WORKSPACE_ROOT"
}

__bazel_complete_targets() {
  local ws
  ws="$(__bazel_get_workspace_root)" || return

  local cur="${words[CURRENT]}"

  # Only complete paths that start with //
  [[ "$cur" == //* ]] || { compadd -S '' '//'; return; }

  local prefix="${cur#//}"          # strip leading //
  local search_dir="$ws/$prefix"

  # If the typed prefix doesn't end with / and isn't empty,
  # we are mid-component — go up one level and use the partial as a glob filter.
  local filter="*"
  if [[ -n "$prefix" ]] && [[ "$prefix" != */ ]]; then
    search_dir="${search_dir:h}"
    filter="${prefix##*/}*"
    prefix="${prefix%${prefix##*/}}"
  fi

  [[ -d "$search_dir" ]] || return

  # Suggest //prefix/... first if the completion directory is a service root (contains src/)
  [[ -d "$search_dir/src" ]] && compadd -S '' "//${prefix}..."

  local -a matches
  local entry
  for entry in "$search_dir"/$~filter(N/); do
    matches+=( "//${prefix}${entry:t}" )
  done

  (( ${#matches} )) || return

  compadd -S '/' -q -p '' -a matches
}

_bazel() {
  local -a subcmds=(
    'build:Build the specified targets'
    'test:Run tests'
    'run:Run the specified target'
    'query:Execute a dependency graph query'
    'cquery:Execute a configured graph query'
    'aquery:Execute an action graph query'
    'coverage:Generate code coverage for tests'
    'mobile-install:Install a target on a mobile device'
    'clean:Remove output files'
    'info:Display runtime info'
    'fetch:Fetch external repositories'
    'sync:Sync all repositories'
    'shutdown:Stop the Bazel server'
    'version:Print Bazel version'
    'help:Print help'
  )

  _arguments -C \
    '1: :->subcmd' \
    '*: :->args' && return

  case "$state" in
    subcmd)
      _describe -t subcmds 'bazel subcommand' subcmds
      ;;
    args)
      __bazel_complete_targets
      ;;
  esac
}

compdef _bazel bazel

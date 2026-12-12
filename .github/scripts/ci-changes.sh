#!/usr/bin/env bash
#
# ci-changes.sh:  decide which macOS jobs a pull request needs, from the files it changes
#
# Prints GitHub Actions outputs (for >> "$GITHUB_OUTPUT"):
#   setup=true|false   run setup.sh with the defaults
#   opt_ins=...        "all", nothing, or the opt-ins to install (space-separated)
#
# Pushes to main, the weekly schedule and manual runs always run everything. A pull request
# runs only what its files can affect; anything unrecognised runs everything, to be safe.
#
# Environment variables:
#   - EVENT: github.event_name
# Expects the pull request's merge commit checked out (actions/checkout's default), with its
# first parent (the base branch) fetched: fetch-depth 2.

set -eo pipefail

if [ "${EVENT:-}" != pull_request ]; then
  echo "setup=true"
  echo "opt_ins=all"
  exit 0
fi

setup=false
all_opt_ins=false
opt_ins=()

add_opt_in() {
  local name=$1 dependant
  [[ " ${opt_ins[*]} " == *" $name "* ]] && return 0
  opt_ins+=("$name")
  # Opt-ins that source this one (java.sh sources java-tools.sh) are affected too.
  for dependant in $(grep -l "opt-in/$name\.sh" scripts/opt-in/*.sh 2>/dev/null); do
    add_opt_in "$(basename "$dependant" .sh)"
  done
}

while IFS= read -r file; do
  case "$file" in
    *.md | LICENSE | test/* | .github/scripts/check-staleness.sh)
      ;;                                        # docs, local VM tests, the ubuntu-only check
    .github/workflows/release.yml | .github/scripts/next-version.sh)
      ;;                                        # releasing installs nothing
    scripts/opt-in/*.sh)
      [ -e "$file" ] && add_opt_in "$(basename "$file" .sh)" ;;   # a deleted opt-in needs no run
    .github/scripts/install-opt-ins.sh)
      all_opt_ins=true ;;
    setup.sh | scripts/common/*)
      setup=true ;;
    *)                                          # helpers, files/, the workflow, check-brew-log.sh, ...
      setup=true
      all_opt_ins=true ;;
  esac
done < <(git diff --name-only HEAD^1 HEAD)

echo "setup=$setup"
if $all_opt_ins; then
  echo "opt_ins=all"
else
  echo "opt_ins=${opt_ins[*]}"
fi

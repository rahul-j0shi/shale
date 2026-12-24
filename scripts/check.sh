#!/usr/bin/env bash
#
# Everything that must pass before work is called done. It runs every check, even after one fails,
# and lists the failures at the end.
#
#   ./scripts/check.sh           # all of it
#   ./scripts/check.sh --quick   # without the Gradle build and tests
#
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

base="origin/main"
branch="$(git branch --show-current)"
failures=()

run() {
  local name="$1"
  shift
  echo "== $name"
  "$@" || failures+=("$name")
}

if [ "$(git config core.hooksPath)" != ".githooks" ]; then
  echo "This clone is not set up, so nothing checks a push. Run ./scripts/setup.sh"
  failures+=("setup")
fi
if [ -n "$(git status --porcelain)" ]; then
  echo "These changes are not committed, so the commit checks cannot see them:"
  git status --short
  failures+=("uncommitted changes")
fi
if [ "$branch" = "main" ] && [ -n "$(git rev-list "$base..HEAD")" ]; then
  echo "This work is on main. Move it to a branch."
  failures+=("work on main")
fi

run "commits" bash scripts/check-commits.sh "$base..HEAD" "$branch"
run "changes" bash scripts/check-changes.sh "$base..HEAD"
run "links" python3 -I scripts/check-links.py
if [ "${1:-}" != "--quick" ]; then
  run "build and fast tests" ./gradlew build --console=plain
  run "crash tests" ./gradlew crashTest --console=plain
fi

echo
if [ "${#failures[@]}" -gt 0 ]; then
  echo "NOT DONE. Failed:"
  printf '  - %s\n' "${failures[@]}"
  exit 1
fi
echo "All checks passed."

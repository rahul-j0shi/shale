#!/usr/bin/env bash
#
# Checks what the commits in a range change, for rules that neither a compiler nor a linter can see.
# CI, the pre-push hook and check.sh run it.
#
#   scripts/check-changes.sh <range>
#   scripts/check-changes.sh origin/main..HEAD
#
set -euo pipefail

range="${1:?usage: check-changes.sh <range>}"
head="${range##*..}"
base="$(git merge-base "${range%%..*}" "$head")"
main_code=(':(glob)**/src/main/**/*.java')
test_code=(':(glob)**/src/test/**/*.java' ':(glob)**/src/testFixtures/**/*.java')
failed=0

report() {
  echo "  $1" >&2
  failed=1
}

has_trailer() { git log --format=%B "$1" | grep -qE "^$2: .+"; }

# A saved example of old data is only ever added.
touched="$(git diff --no-renames --diff-filter=MDT --name-only "$base" "$head" -- ':(glob)**/golden/**')"
if [ -n "$touched" ]; then
  report "saved example files were changed or removed. They prove that old data still reads. Put back:"
  sed 's/^/    /' <<<"$touched" >&2
fi

# A new format version comes with its page, an example file and a note in the commit.
if git diff -U0 "$base" "$head" -- "${main_code[@]}" | grep -qE '^\+.*FORMAT_VERSION = '; then
  git diff --name-only "$base" "$head" | grep -q 'format\.md$' || report "FORMAT_VERSION changed but no format.md did"
  git diff --diff-filter=A --name-only "$base" "$head" | grep -q '/golden/' ||
    report "FORMAT_VERSION changed but no example file was added under golden/"
  has_trailer "$base..$head" Format-Change || report "FORMAT_VERSION changed but no commit has a 'Format-Change:' line"
fi

for commit in $(git rev-list --no-merges "$base..$head"); do
  short="$(git log -1 --format='%h %s' "$commit")"
  files="$(git show --format= --name-only "$commit")"
  case "$(git log -1 --format=%s "$commit")" in
    fix*)
      if grep -q '/src/main/' <<<"$files" && ! grep -qE '/src/(test|testFixtures)/' <<<"$files"; then
        report "$short: a fix comes with a test that fails without it, in the same commit"
      fi
      ;;
    perf*)
      has_trailer "$commit^!" Benchmark || report "$short: a perf commit needs a 'Benchmark:' line with before and after"
      ;;
  esac
done

# Fewer tests than before needs a reason that a reader can find.
test_change="$(git diff -U0 "$base" "$head" -- "${test_code[@]}" | awk '
  /^[+-][[:space:]]*@(Test|Property|ParameterizedTest|RepeatedTest)([^A-Za-z]|$)/ { n += /^\+/ ? 1 : -1 }
  END { print n + 0 }')"
if [ "$test_change" -lt 0 ] && ! has_trailer "$base..$head" Removes-Test; then
  report "there are $((-test_change)) fewer tests than before. Put them back, or say why with a 'Removes-Test:' line"
fi

# Planning numbers go stale in code. Only new lines count, so a line that merely moved is left alone.
labels="$(git diff -U0 "$base" "$head" -- "${main_code[@]}" | awk '
  /^(\+\+\+|---)/ { next }
  { text = substr($0, 2); gsub(/^[[:space:]]+/, "", text) }
  /^-/ { old[text] = 1 }
  /^\+/ { added[++n] = text }
  END { for (i = 1; i <= n; i++) if (!(added[i] in old)) print added[i] }' |
  grep -E '(^|[^A-Za-z0-9_])(M[0-9]+(\.[0-9])?|SH-[0-9]+|[ND][0-9]{1,2})([^A-Za-z0-9_]|$)' |
  grep -vE 'TODO\([a-z]+, M[0-9.]+\): ' || true)"
if [ -n "$labels" ]; then
  report "new code names a milestone, defect or rule number. Say what it means instead:"
  sed 's/^/    /' <<<"$labels" >&2
fi

# Each sync says what it makes safe.
unmarked="$(git grep -n '' "$head" -- "${main_code[@]}" | awk -F: '
  { text = $0; sub(/^[^:]*:[^:]*:[^:]*:/, "", text) }
  text ~ /DURABILITY:/ { seen[$2] = $3 }
  text ~ /\.force\((true|false)\)/ && text !~ /^[[:space:]]*(\*|\/)/ {
    if (!($2 in seen) || $3 - seen[$2] > 3) print $2 ":" $3
  }')"
if [ -n "$unmarked" ]; then
  report "a sync has no '// DURABILITY:' comment above it that says what is now safe:"
  sed 's/^/    /' <<<"$unmarked" >&2
fi

if [ "$failed" -ne 0 ]; then
  echo "change check failed for $range" >&2
  exit 1
fi
echo "change check passed for $range"

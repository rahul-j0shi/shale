#!/usr/bin/env bash
#
# Checks the commits in a range, and optionally a branch name, against the repository's rules
# (documentation/conventions/commits.md). CI and the pre-push hook both run this script.
#
#   scripts/check-commits.sh <range> [branch]
#   scripts/check-commits.sh origin/main..HEAD m06/leveled-compaction
#
set -euo pipefail

EMAIL="rahuljoshi0925@gmail.com"
NAMES='^(Rahul|Rahul Joshi)$'
BRANCH='^((m[0-9]{2}(-5|[a-z])?|fix|perf|refactor|docs|build|spike)/[a-z0-9]+(-[a-z0-9]+)*|adr/[0-9]{4}(-[a-z0-9]+)+)$'
SUBJECT='^(feat|fix|perf|refactor|test|docs|build|style|chore)(\([a-z]+\))?: [^ ].*[^.]$'
ASSISTANT_TRAILER='^(co-authored-by:|[a-z]+-session:|[^a-z]*(generated|made|created|written) (with|by) .*(claude|codex|copilot|cursor|gemini|chatgpt|openai|anthropic))'

range="${1:?usage: check-commits.sh <range> [branch]}"
branch="${2:-}"
failed=0

report() {
  echo "  $1" >&2
  failed=1
}

if [ -n "$branch" ] && [ "$branch" != "main" ] && ! [[ "$branch" =~ $BRANCH ]]; then
  report "branch '$branch' must look like m06/leveled-compaction, fix/wal-torn-tail or adr/0012-manifest"
fi

commits="$(git rev-list "$range")"
for commit in $commits; do
  short="$(git rev-parse --short "$commit")"
  subject="$(git log -1 --format=%s "$commit")"
  parents="$(git log -1 --format=%P "$commit" | wc -w)"

  for role in a c; do
    name="$(git log -1 --format="%${role}n" "$commit")"
    email="$(git log -1 --format="%${role}e" "$commit")"
    if [ "$email" != "$EMAIL" ] || ! [[ "$name" =~ $NAMES ]]; then
      report "$short has $([ $role = a ] && echo author || echo committer) $name <$email>"
    fi
  done

  if git log -1 --format=%B "$commit" | grep -qiE "$ASSISTANT_TRAILER"; then
    report "$short names a co-author, an AI tool or a session; the owner is the only author"
  fi
  if [ "$parents" -gt 1 ]; then
    report "$short is a merge commit; rebase and fast-forward instead"
  elif ! [[ "$subject" =~ $SUBJECT ]]; then
    report "$short subject is not '<type>(<scope>): <subject>': $subject"
  elif [ "${#subject}" -gt 72 ]; then
    report "$short subject is ${#subject} characters; the limit is 72"
  fi
done

if [ "$failed" -ne 0 ]; then
  echo "commit check failed for $range; see documentation/conventions/commits.md" >&2
  exit 1
fi
echo "commit check passed: $(echo "$commits" | grep -c . || true) commit(s) in $range"

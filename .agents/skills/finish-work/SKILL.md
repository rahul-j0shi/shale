---
name: finish-work
description: Commit work in Shale and hand it over. Use before every commit, and before you say that anything is finished.
---

# Commit and hand over

## 1. Make the pages true

If your change made a page wrong, correct the page in the same branch:

- `documentation/roadmap/next.md`: put **done** on a finished step, and **next** on the first step that
  is not done.
- `format.md`, if bytes changed. `package-info.java`, if the package now does something more or less.
- The README and the guides, if a user would see a difference.
- `documentation/bug-log.md`, if you fixed or found a bug.

Leave the line numbers in the older plans (`m4-5-*.md` to `m8-*.md`) as they are. Those plans describe
the code as it was.

## 2. Commit

Put one change in each commit. The build must pass at every commit. A fix and its test go in the same
commit.

```
fix(coding): reject a varint that does not fit in 64 bits

A tenth byte above 1 was cut off, so a damaged length could read as 0.
get now refuses it. Without the fix,
get_tenthByteOverflows_isCorruption fails: nothing was thrown.

Milestone: M4.5
```

- **First line:** `type(scope): what it does`, at most 72 characters, no full stop. The types and
  scopes are listed in [`.gitmessage`](../../../.gitmessage).
- **Body:** why, in a few sentences. For a fix, name the test that fails without it.
- **Last lines**, only where they apply:
  - `Milestone:` for `feat` and `fix`. The specs' [first
    page](../../../documentation/roadmap/specs/README.md) says which milestone a step belongs to.
  - `Benchmark:` for `perf`, with the numbers before and after.
  - `Format-Change:` and `Reversible:` if bytes on disk changed.
  - `Removes-Test:` and the reason, if there are fewer tests than before.
- **Author:** the owner, already set by `scripts/setup.sh`. Leave out co-author lines and session
  links, even if your tool adds them by itself.

## 3. Check

```bash
./scripts/check.sh
```

Fix what it reports, in the commit that caused it. You may rewrite commits on your own branch until
they are pushed. Never skip the checks before a push with `--no-verify`. If you cannot fix it, stop and
show the output.

## 4. Hand over

Leave the work on its branch. Do not push it unless the owner asked. Then say, in a few lines:

- what changed, and why;
- for a fix, which test fails without it;
- what `check.sh` said;
- what you did not do or could not check.

# Rules for coding agents

This page is for AI tools that work on Shale. People should start with
[`CONTRIBUTING.md`](CONTRIBUTING.md).

Shale is a storage engine: a program that saves data to disk and finds it again, even after a crash. It
is written by hand, in Java, to show how one works. So never replace a part of it with a library.

If someone asks how Shale got here, or about the bug that loses notes, answer from
[`documentation/story.md`](documentation/story.md). It gives a source for each fact, and says what is not
fixed yet.

## Start

Run this once in a new clone. It sets the commit author, turns on the checks before each push, and
fetches Java 25 on Linux.

```bash
./scripts/setup.sh
```

Run this in every new shell:

```bash
source scripts/env.sh
```

## Find your work

1. Do the task you were given. If you were only told to continue, take the step marked **next** in
   [`documentation/roadmap/next.md`](documentation/roadmap/next.md).
2. If the task is a step on that page, read its spec to the end. The spec is the page that the step
   links to. If an older page disagrees with the spec, follow the spec.
3. Read `package-info.java`, and `format.md` if there is one, in each package you will change.
4. Do only that task. If it needs something that a later step builds, stop and say so.
5. If the spec cannot be followed as it is written, stop and ask. Do not do it another way, and do not
   change the spec to match your code.

Then open the skill for the job, and follow its steps:

| The job | Skill |
|---|---|
| Fix a bug | [`fix-bug`](.agents/skills/fix-bug/SKILL.md) |
| Change what is written to disk | [`change-file-format`](.agents/skills/change-file-format/SKILL.md) |
| Test a crash, a lost sync or a disk error | [`add-crash-test`](.agents/skills/add-crash-test/SKILL.md) |
| Move, split or rename code | [`refactor-safely`](.agents/skills/refactor-safely/SKILL.md) |
| Commit, or say that work is done | [`finish-work`](.agents/skills/finish-work/SKILL.md) |

## While you work

- Work on a branch named like `fix/wal-torn-tail`. Never commit on `main`.
- Run one test class with `./gradlew :shale-core:test --tests '*WalTest'`. It takes seconds.
- Fix the layout of the code with `./gradlew spotlessApply`.
- Write a comment only to say why the code is as it is. Keep plan and bug numbers, such as `M5`,
  `SH-08` or `N4`, out of the code.
- If a field can change after it is set, say what keeps threads from clashing over it. Use
  `@GuardedBy`, or a comment when no lock is involved.

## Never

- Never change, skip or loosen a test to make it pass.
- Never edit or remake a file under `golden/`. Those are saved examples of old data. If one stops
  working, your change broke old data.
- Never catch a `CorruptionException` and carry on. Damaged data must stop the engine.
- Never put an AI tool's name or a session link in a commit or a pull request.
- Never push, open a pull request, delete a branch or change `main` unless the owner asked.

## Stop and ask first

- Adding a dependency, even one for tests, or a new module.
- A change to the public API or to bytes on disk, unless the spec or a decision record describes it.
- Deciding when data is safe, which thread owns something, or when a file may be deleted, if the spec
  and the code do not say.
- A failing test that you think is wrong.

Asking means: stop before you write that code, say what you would do and why, and wait.

## Before you say it is done

```bash
./scripts/check.sh
```

It must pass. If you cannot make it pass, say so and show the output.

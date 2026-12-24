# How the agent rules work

This page is for people. It explains what tells a coding agent what to do in Shale, and what stops it
when it gets something wrong. Agents read [`AGENTS.md`](../AGENTS.md) instead.

A few words come up often:

| Word | What it means |
|---|---|
| Coding agent | An AI tool that writes code, such as Claude Code or Codex |
| Commit | One saved change to the code, with a message that says why |
| Branch | A separate copy of the code to work in. The main copy is called `main` |
| Push | Send commits to GitHub |
| Pull request | A request on GitHub to add a branch to `main` |
| Build | Turn the code into a program and run its tests |
| Sync | Make the disk really keep the data, so that a power cut cannot lose it |
| Spec | The page that says what one step must build, and how to know it is finished |

## The files

| File | What it is for |
|---|---|
| [`AGENTS.md`](../AGENTS.md) | The rules an agent reads every time. Change them here, not in `CLAUDE.md` |
| `CLAUDE.md` | One line that makes Claude Code read `AGENTS.md` |
| [`skills/`](skills/) | Step-by-step guides, one for each kind of job. An agent opens one only when it needs it |
| `.claude/skills` | A link to the same folder, because Claude Code looks there |
| `.claude/settings.json` | Stops Claude Code from adding its name to commits |
| [`next.md`](../documentation/roadmap/next.md) | What to build next |
| [`check.sh`](../scripts/check.sh) | One command that runs every check |

Codex and GitHub Copilot read `AGENTS.md` and `.agents/skills` without any setup. Gemini CLI finds the
skills, but reads `AGENTS.md` only if you add it to `context.fileName` in its settings. In any other
tool, `AGENTS.md` is enough, because it links to each skill.

## What checks each rule

Words alone do not stop a mistake. Where a check is possible, there is one. `check.sh` runs them on
your computer, and GitHub runs them on every pull request. The quick ones also run before each push.

Some of these rules are not in `AGENTS.md`. When a check fails, it says what to do, so the rule does
not need a line there.

| Rule | What checks it |
|---|---|
| The owner is the only author. No AI names or session links | `check-commits.sh` |
| Commit messages and branch names have the right form. No merge commits | `check-commits.sh` |
| Saved example files are only added, never changed | `check-changes.sh` |
| A new format version has a page, an example file and a `Format-Change:` line | `check-changes.sh` |
| A fix comes with a test in the same commit | `check-changes.sh` |
| Tests are not removed without a reason | `check-changes.sh` |
| A speed change gives its numbers | `check-changes.sh` |
| New code has no plan or bug numbers, such as `M5` or `SH-08` | `check-changes.sh` |
| Every sync has a `// DURABILITY:` comment | `check-changes.sh` |
| Pages, headings and scripts named in the rules exist | `check-links.py` |
| No library in `shale-core` | The build |
| No skipped test, no `Thread.sleep`, no random number without a seed | The build (Checkstyle) |
| Code layout | The build (Spotless) |
| The history of `main` is not rewritten | Only the check before each push. `setup.sh` turns that on |

Five things have no check. When you review a change, look at them yourself:

- Did the agent stop and ask when it should have?
- Does each new test fail without the fix?
- Did an old test get weaker while keeping its name?
- Does every commit build? The checks build only the last one.
- Do the comments say why the code is as it is?

## How to change the rules

Add a rule only when an agent has made a mistake, and the code alone could not have shown it the right
way. If a script can catch the mistake, write the script and leave the rule out. When you add a line,
look for one to remove. Long rules cost time and are followed less.

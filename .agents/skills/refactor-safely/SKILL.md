---
name: refactor-safely
description: Move, split, rename or tidy Shale's code without changing what it does. Use for any refactor/ branch, for splitting Shale.java, and for comment clean-ups.
---

# Move code without changing what it does

## 1. Check that tests cover it

Find the tests for the code you will move. If the code does something that no test checks, write a test
for it first. Commit that test on its own, before you move any code.

## 2. Move in small steps

- One move for each commit. The build passes after every one.
- Rename in one commit. Split or move in another.
- Tests change only their imports and names. If an expected value has to change, you changed what the
  code does. Undo that step.

## 3. Leave bugs where they are

If you find a bug, do not fix it here. A fix hidden inside a move is easy to miss. Move the code as it
is. If the bug is not in the [bug log](../../../documentation/bug-log.md), add a row for it in its own
commit. Tell the owner.

## 4. Keep these the same

- Bytes on disk: nothing under `golden/` changes.
- The order of writing, syncing, renaming and deleting files.
- Which lock is held, and which thread does the work. Keep each `@GuardedBy` note with its field.
- Every `// DURABILITY:` line, next to its sync.

When you move a comment, keep its reason. Leave out any plan or bug numbers in it, such as `M5` or
`N4`.

## Done when

- `git diff origin/main -- shale-core/src/test` shows new tests, and otherwise only imports and names.
- [`finish-work`](../finish-work/SKILL.md) is done.

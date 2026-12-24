# Cleanup list, file by file

> Each step says what to do and why in plain words, then gives the details for whoever builds it.
> [What is next](../next.md) · [Words and codes](README.md)

Programmers leave notes in their code to help the next person. Shale has 923 lines of notes beside 2,011 lines of code, and many of them don't help. Some repeat the code. Some tell old history. Some defend a decision that nobody is questioning.

This list says which notes go and which stay. Most of the cleaning is step 1.6 of [Phase 1](phase-1.md), the step-by-step plan.

Each section below says what we do and why. The lists you can open are for whoever does the cleaning.

## Notes to keep

Seven notes must stay, because each one warns about a real mistake. Without them, someone could break Shale while trying to improve it.

| Where | What it explains |
| --- | --- |
| `Shale`: `append`, `switchAndFlush`, `open` | The log is written before the memtable. A table is safe before its log goes. Drop the `D3:` in front |
| `WalWriter` | The `// DURABILITY:` line on the sync |
| `WalWriter`, near the checksum | Which bytes the checksum covers |
| `SkiplistMemtable` | Why the height is published before linking, and which writes need release ordering |
| `MergingIterator.next` | Take the entry off the heap before moving it forward, because a heap entry must not change in place |
| `SSTableIterator` | Why the index is searched by last key, and why a seek may move on to the next block |
| `InternalIterator` | Who owns the returned arrays, and for how long |

## Labels to remove everywhere

The notes are full of short labels, such as N4 and M3. They stand for rules and old plans that a new reader has never seen. The labels go, and the useful sentences around them stay.

| What | Lines | Do |
| --- | --- | --- |
| Rule numbers, such as `(N4)` | 26 | Delete the number and keep the sentence |
| `D3`, `D4` | 5 | The same. `D3` also names a database milestone |
| Section numbers, such as `java-style.md §6` | 22 | Delete. Keep one `format.md` link per format class |
| Milestones, such as "at M3" | 27 | Delete. Several are already wrong |
| `ADR-00NN` | 46 | Keep one per class, where the decision matters |

## Notes to fix, file by file

Some notes are too long, some are out of date, and one is simply wrong.

Do these in 1.6 unless the row names another step.

| File | Problem | Do |
| --- | --- | --- |
| `Shale.java` | The class comment calls itself the "M3 slice" and names the wrong milestone for background flush | Rewrite in about 10 lines, in 1.7 |
| `Shale.java` | "Until M4 this…" and other history | Delete in 1.4 |
| `Cursor.java` | One comment says the caller keeps the arrays. Another says do not change them | They are copies. Say so once, in 1.7 |
| `Durability.java` | `GROUP` explains a rejected design | One line: today it is the same as `SYNC`. In 1.7 |
| `CorruptionException.java` | "Added at M3; at M0 the offset…" | Delete in 1.14 |
| `StorageBackend.java` | A style-guide reference beside a null return | Say it plainly: returns null when absent |
| `iterator/package-info.java` | 38 lines that repeat three classes | About 8: the three roles and the order |
| `InternalIterator.java` | 46 of its 69 lines are comments | About 15: order, lifetime, ownership, errors |
| `MergingIterator.java` | A long defence of using `PriorityQueue`, and a paragraph on rare bugs | Delete the defence. Keep "ties cannot happen; the index keeps the order fixed" |
| `MergingIterator.java` | Says it closes every child even if one throws. The code does not | Fix the comment |
| `ReconcilingCursor.java` | 57 comment lines. Its three rules appear three times | Keep one list of the rules |
| `Memtable.java`, `SSTableReader.java`, `SSTableIterator.java` | What they replaced, and when | Delete. Keep the two `SSTableIterator` rules above |
| `TreeMemtable.java` | "The M1 memtable; the skiplist arrives at M2" | Say what it is now: the simple one that tests compare against |
| `SkiplistMemtable.java` | Notes about a future arena | Delete. Step 4.3 has it |
| `SSTableWriter.java` | Backticks in Javadoc, which print as plain characters | Use `{@code}` |

## Small fixes on the way

Four small things in the code itself are also in the wrong place or not used. We fix each one when we are working on that file anyway.

| File | Do | Step |
| --- | --- | --- |
| `InternalKey.java` | Make `encodedLength` private. Nothing else uses it | 1.1 |
| `SSTableWriter.java`, `WalWriter.java` | Move the copied `writeFully` loop, and the reader's `readAt`, into `PosixEnv` | 1.12 |
| `WalWriter.java` | Stop opening its file for reading, which it never does | 1.12 |
| `Clock.java` | Remove `epochMillis`, which only tests use | 1.12 |

## The project's own pages

The project also has many pages of text about Shale. They hold about 11,000 lines, over five times as many as the code. Most of them are good. But several still describe a large database that was planned and never built. Step 0.4 of the plan corrects them.

- What to change in step 0.4

  | Where | Do |
  | --- | --- |
  | Docs map, architecture index, project scope, guide, FAQ | Replace the repeated status with a link |
  | FAQ, project scope diagram 3, 13 glossary rows, `on-disk-formats.md` §6, the SQL test section in `testing.md` | Move the SQL parts to `roadmap/later/` |

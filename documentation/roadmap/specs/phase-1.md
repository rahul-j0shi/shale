# Phase 1: never lose data

> Each step says what to do and why in plain words, then gives the details for whoever builds it.
> [What is next](../next.md) · [Words and codes](README.md)

**In short:** Shale could lose or damage data in 13 known ways. Phase 0 fixes four of them, and this phase fixes the other nine. Then it builds tests that break Shale on purpose, thousands of times, to show that nothing gets lost any more. About 37 days of work.

**Finished when:** no known fault is left, and the tests print how many crashes Shale survived.

Words such as *log*, *sync* and *flush* are explained in [Words and codes](README.md).

The [bug log](../../bug-log.md#open-defects) lists the 13 faults.

Follow this page from top to bottom. It starts with step 1.10, because 1.7 to 1.9 moved to Phase 0.

## Part A: finish the log · 2.5 days

Phase 0 closed the cracks in the log. One question about the log is left: what should Shale do after a messy power cut?

### 1.10 When a crash looks like damage · 2.5 days

If the power fails while Shale is writing, the last entry in the log may be cut short. That is normal. Nobody was told that this entry was saved, so Shale can safely drop it.

Sometimes a power cut is messier, and the end of the log is filled with rubbish. Then there are two possibilities. Either the last entry was never finished, or it was saved and got damaged later. The file alone cannot tell us which one it was. So Shale does not guess, because a wrong guess could throw away something that was saved. It stops, says where the rubbish starts, and changes nothing.

Then you decide. One command cuts off the messy end, and Shale opens again. The command keeps a copy of what it cut, and tells you how much that was.

Damage in the middle of a log never comes from a normal crash. Shale stops there too, and the command will not cut it, because good entries come after it.

- **Start from:** M4.5 Step 5. Finishes SH-08 and SH-18.
- **Files:** `WalWriter.close`, `Shale.open` and a new `LogRepair`. Step 1.4 later moves the code out of `Shale`.

| The end of the newest log | What `open` does |
| --- | --- |
| The file simply ends inside an entry | Drops that entry and opens |
| Only zeros, from where the next entry would start | Drops the zeros and opens |
| An entry starts, then turns into zeros or rubbish | Refuses, with the file and the offset |
| Damage, with readable entries after it | Refuses |
| An older log with any of these | Refuses |

- **Why not forgive more:** for the last entry, nobody can tell a crash from damage by looking at the file. A [2018 study](https://pages.cs.wisc.edu/~aws/papers/fast18.pdf) of logs says so too.
- **The command:** `LogRepair Shale.repairLog(Path directory)`.
  - It returns the file, the offset, the bytes cut, and where the copy is.
  - It writes the copy, `<log>.cut`, and syncs it **before** it shortens the log.
  - It touches only the newest log. If nothing is wrong, it does nothing. It throws and changes nothing if another file is damaged, or if a readable entry comes after the damage. To find out, it tries every later offset, because damage can hide where the next entry starts.
  - Never make it a setting. A standing "yes" would bring silent loss back.
- **Ask the owner first:** the command is a new public method. It also amends ADR-0024, which says that there is no repair tool.
- **Other rules:**
  - A log is synced before the next one takes writes.
  - An `open` that fails has deleted nothing except `*.tmp` files.
- **The price:** an old v1 log cut inside its last record now refuses to open, because v1 cannot tell a crash from damage. The same command repairs it.
- **Tests:** `ShaleRecoveryBoundaryTest`, `WalV1TailTest` and a new `LogRepairTest`. For every cut, fill the rest with zeros and then with rubbish. `open` gives exactly the finished entries or refuses. After the repair, it always gives exactly the finished entries.
- **Expect:** in the prototype, PR #5's code refused 519 of 531 logs that ended in zeros and all 531 that ended in rubbish. It never gave a wrong answer.
- **How rare is it?** ADR-0024 argues that the usual file systems on Linux and macOS do not leave rubbish. Nobody has measured it here.
- **Crack page then:** add a messy power cut that shows the refusal and the repair.

## Part B: tidy the code · 6.5 days

Most of Shale's code sits in one long file. It is hard to fix one thing in it without disturbing another. So before we fix the other faults, we sort the code into smaller files. For someone who uses Shale, nothing changes.

One class, `Shale`, does most of the work today, and every later milestone would edit it. Split it first. Nothing here changes behaviour or a single byte on disk. Branches start with `refactor/`.

**The package map this leads to**

```
Public, listed in module-info.java
dev.shale · Shale, options, Cursor, errors
dev.shale.env · All file work: Env, PosixEnv
dev.shale.annotations · ThreadSafe, Immutable
Hidden from users below here
dev.shale.engine · Wires the parts together: writes, reads, flush, recovery
wal
memtable
sstable
iterator
manifest · from 1.15
compaction · from 2.6
filter · from 2.14
dev.shale.internal · Shared basics: number coding, keys, log framing, lifecycle
```

### 1.1 One name for each thing · 0.5 day

Some things in the code have two names, and some are written out twice. That is how mistakes creep in: someone fixes one copy and forgets the other. This step gives each thing one name and one home.

| Today | Becomes |
| --- | --- |
| `Memtable.Entry`, `SSTableReader.Entry` and the test's `Drain.Entry` | One record, `InternalEntry(byte[] internalKey, byte[] value)`, in `internal/key` |
| `Block.Iterator` | `BlockIterator`, in its own file |
| `TRAILER_BYTES`, written twice | `InternalKey.TRAILER_BYTES` |
| `NO_VALUE` and `FALL_THROUGH`, two empty arrays that mean different things | A small private `Lookup` result: found, deleted, or not here |
| "frozen" memtable | "immutable" memtable |
| `ReferenceCounted` in `iterator` | Moves to `internal/lifecycle` |

- **Trap:** a stored empty value must come back as an empty array, not as "absent". Test that through a memtable and through a table **before** changing the code.

### 1.2 Close what you opened · 0.5 day

Starting Shale means opening many files. If the fifth one turns out to be broken, the first four must be closed again. This step adds a small helper that remembers everything it opened. If something goes wrong, it closes all of it.

- **Build:** `internal/lifecycle/Closer`, about 40 lines, with `register`, `close` and `release`. Use it in `Shale.open` and `SSTableReader.open`.
- **Rules:** it closes in reverse order. The first failure is thrown and later ones are attached to it. `release()` hands everything over, and `close()` then does nothing. It is not thread-safe.
- **Test:** `CloserTest` covers the order, two failures at once, release, and registering after close, which must throw.

### 1.3 Test first, move later · 1 day

Before you move the furniture, you take photos. Afterwards you can check that everything is back. Here, the photos are tests. They write down what each part of Shale does today. After the code has moved, we run them again to check that it still does the same.

- **Build:**
  - `InternalIteratorContract`, run on the skiplist, tree, table and merge iterators: seek before, on, between and past keys; an empty source; `next` past the end; close twice.
  - `MemtableContract`, run on the skiplist and the tree: order, `ceiling`, growing size, and an iterator that sees a stable start.
- **Remove:** what these repeat from `MemtableIteratorTest` and `SSTableIteratorTest`.
- **Done when:** testing a new implementation takes a subclass of a few lines.

### 1.4 Split one big file by job · 2.5 days

One file does many different jobs today: saving, finding, starting up, cleaning up and more. This step gives each job a file of its own. If the split is done right, nobody can tell from the outside, and every old test still passes.

`Shale.java` has 463 lines. It becomes a thin front door to a new package, `dev.shale.engine`.

| New type | Its one job | Taken from |
| --- | --- | --- |
| `Engine` | Wires the parts, opens and closes | `open`, `close` |
| `EngineState` | Open or closed. Failed is added in 1.17 | new |
| `DbFiles` | Names, numbers, creates and deletes files | `filesInOrder`, `numberOf`, `segmentName`, `sstableName`, `deleteTempTables` |
| `Recovery`, `WalReplay` | Rebuild the state at open | first half of `open` |
| `WritePath` | Number the write, log it, insert it, switch memtables | `append`, `switchAndFlush` |
| `FlushJob` | Turn a full memtable into a table | `flushToSSTable` |
| `ReadPath` | `get` and `scan` | `get`, `resolve`, `scan` |
| `ReadView` | The memtables and tables a read uses | the private record |

- **Rules:**
  - Only `Engine` is public.
  - A new `ReadView` appears in one volatile write, and nobody keeps a private copy of the table list.
  - Only `WritePath` touches the log, the sequence counter and the active memtable, under one lock.
- **Do not fix bugs here.** They move as they are and get their own fix and test later.
- **Commits, each passing:** `Engine` first, with everything from `Shale` moved in as it is; then `DbFiles`; `WalReplay` and `Recovery`; `ReadView` and `ReadPath`; `FlushJob` and `WritePath`. With `Engine` first, the other types never have to be public.
- **Done when:** the engine is the only field in `Shale`, and the tests changed only their imports.

### 1.5 Hide the inside · 1 day

A good machine has a few buttons on the outside and keeps its gears inside. Shale's gears are all within reach today. If other programs start to use them, we can never change them, because that would break those programs. This step hides everything except the parts that people are meant to use.

- **Build:**
  - Move `ThreadSafe`, `NotThreadSafe` and `Immutable` to `dev.shale.annotations`. Public types carry them, so the module does not compile if they stay hidden.
  - Add `module-info.java`, exporting `dev.shale` and `dev.shale.annotations`. 1.12 adds `dev.shale.env`.
  - Leave that file out of Checkstyle, whose version here cannot read it.
  - Ban hidden packages in `shale-bench` imports, except in its micro benchmarks. Ban imports of engine in the parts below it.
  - Correct `naming.md`: not exported means internal. ADR-0026.
- **Limit:** this stops only users whose own code is a module. Others can still reach inside, so the README says which packages are the API.
- **Tried:** on a scratch copy, the full build passes.

### 1.6 Clean up the notes in the code · 1 day

Programmers leave notes in their code to explain it. Many of Shale's notes repeat the code or tell old history. This step removes those. It keeps the ones that warn about something real.

Work through the [cleanup list](cleanup-list.md), one commit per package, comments only. Then make the build enforce it: no milestone, defect or rule numbers in main code, and Javadoc on public types.
- **Test:** compile before and after with `-g:none`. The class files must be identical.

## Part C: fix the other faults · 17 days

Nine of the 13 known faults are left. These steps fix them, in the new, smaller files. As before, we write the code fresh and check it against the earlier attempt.

The rules for using PR #5 are the ones under "Close the cracks" in Phase 0.

### 1.11 Check that a file fits together · 2 days

Each of Shale's data files (the sheets in the clerk's cabinet) is built like a book. First come the pages, then an index, then one last line. Shale reads the last line first, because it says where the index starts. If that line is damaged, Shale looks in the wrong place. This step checks that all the parts fit together exactly, with no gap and no overlap.

A table's parts must fit together exactly: data blocks in rising order, then the metaindex, then the index, then the footer, with no gaps between the last three.
- **Start from:** M4.5 Step 6. Closes SH-14, SH-15, SH-16 and B5. The format does not change.
- **Files:** `Block`, `BlockHandle`, `Footer`, `SSTableReader`.
- **One more fault, not in the bug log yet:** `Block.parseEntryAt` turns three lengths into an `int` without checking them, and `firstKeyAtRestart` does the same with one. A key length of 2³² + 9 is read as 9, with no error. Other bad lengths throw `NegativeArraySizeException`, or run out of memory. Add it to the bug log, and use the rule from 1.8. The block's checksum catches accidental damage first, so this matters for a block that was written wrongly.
- **A mistake in the M4.5 plan, §2.4:** it says that an empty block has restart count 0. `BlockBuilder` writes 1, with one restart at offset 0, and `format.md` agrees. Every table holds such a block today. With the plan's rule, Shale would refuse its own tables. The right rule: the count is at least 1, and a block with no entries has exactly one restart, at 0. Correct the plan.
- **Test:** flip every bit of a table. `sstable/format.md` already claims this, so make it true.
- **Then:** tag `m4.5-integrity`. The two silent-loss bugs are gone.

### 1.12 One door to the disk · 2 days

To test a power cut, we need a disk that a test can "unplug". That works only if everything Shale reads and writes goes through one door. This step builds the door. A test can then put a pretend disk behind it.

- **Start from:** M5 Step 2.
- **Build:** `dev.shale.env` with `Env`, `ReadableFile`, `WritableFile` and `PosixEnv`, and a public `ShaleOptions`:

```java
public record ShaleOptions(
    long writeBufferSizeBytes, long manifestRolloverBytes,
    Env env, Clock clock, Metrics metrics) {
  public static ShaleOptions defaults();
  public ShaleOptions withWriteBufferSizeBytes(long bytes);  // one per field
}
public static Shale open(Path directory);
public static Shale open(Path directory, ShaleOptions options);
```
- **Rule:** no default `Env` anywhere except in `ShaleOptions.defaults()`. A hidden one would let a crash test use the real disk without anyone noticing. Checkstyle bans `Files` and `FileChannel` outside `dev.shale.env`.
- **Remove:** the two old `open` methods. Nothing has been released, so nobody depends on them.
- **Tests:** `EnvContractTest`, and every existing test moved to the new `open`.
- **Also update:** the README example, `try-shale.jsh` and the embedding guide.

### 1.13 A pretend disk that fails on command · 2 days

This is the pretend disk. It can lose power at any moment we choose. Then it forgets everything that had not really reached the disk, just as a real computer does. It can also act like a broken disk that refuses to save, so we can see how Shale reacts.

`FaultInjectionEnv` behaves like a machine that loses power: it keeps exactly what was synced.
- **Start from:** M5 Step 3 and §2.7. It lives in `src/testFixtures`.
- **It can:** crash at any file operation, fail one operation, keep a random part of the unsynced data, count open files, and undo a create, rename or delete whose folder was not synced.
- **Add:** `ignoreSync(Predicate<SyncPoint>)`, which pretends that a sync happened. 1.20 uses it to check the tests themselves. A `SyncPoint` is a file, or a folder plus its changes since its last sync, so a test can pick one sync out of several.
- **Limit:** real disks can also reorder and damage data. This does not, and its Javadoc says so.

### 1.14 Start and stop cleanly · 2 days

These are six small fixes for things that go wrong when Shale starts or stops. One example: Shale keeps its files in a folder. Today, two programs can open the same folder and ruin each other's data. After this step, the second one is turned away.

- **Start from:** M5 Step 4. Closes SH-04 and SH-09.
- **One commit each:**
  - sync a new log's header and its folder;
  - sync the folder after a table is renamed;
  - closing twice does nothing, and later calls throw;
  - a `LOCK` file keeps a second process out;
  - file numbers past 999,999 work;
  - corruption errors name the file.
- **Tests:** `ShalePowerLossTest`, `ShaleLifecycleTest`, `ShaleFileNumberTest`.

### 1.15 Write down which files count · 2 days

When Shale starts today, it looks at the files in its folder and trusts all of them. A half-finished file, left behind by a crash, could be trusted too. This step builds a list of the files that count, called the manifest. Once the list is in use, in step 1.17, a file that is not on it is ignored.

- **Start from:** M5 Step 5 and PR #5's `manifest/format.md`. ADR-0012 first.
- **Format:** version 2, on v2 framing, as in PR #5, with one new field in the file entry (tag 7):

| Field | Stored as |
| --- | --- |
| level | varint32 |
| file number | varint64 |
| **run number, new** | varint64 |
| size in bytes | varint64 |
| smallest and largest sequence | varint64 each |
| smallest and largest internal key | varint32 length, then bytes, each |

- **Why the new field:** when a level holds several runs, reads must know which is newer. The largest sequence number does not tell you. A prototype that used it gave wrong answers in 21 of 400 random histories. With a run number it gave none.
- **Rule:** in one level, a higher run number is always newer. A run's number is the file number of its first file, so each flush starts a run.
- **Why now:** no manifest has been released, so adding a field costs nothing. Later it would need a third version.
- **Reject:** everything PR #5 rejects, and a run number of 0 or above the file number.
- **Tests:** encode and decode, every bit flipped, `CurrentFileTest`, and a golden file built by hand from the format page, not by the new writer.
- **Commit trailers:** `Format-Change: manifest v2: new file` and `Reversible: no: on-disk format`

### 1.16 Know when a file can be deleted · 3 days

Old files must be deleted at some point, but never while someone is still reading them. So Shale counts readers. It deletes a file only when the file is off the list **and** nobody is reading it. A library does the same: it throws an old book away only after the last reader has brought it back.

- **Start from:** M5 Step 6 and §2.5.
- **Files:** `manifest/FileMetadata`, `Version`, `VersionSet`, `ManifestWriter`; `engine/ReadView`; `SSTableReader.markObsolete`.
- **Two changes:** level 0 is ordered by run number, newest first. And readers hold only a `ReadView`, which holds the rest, so there is one thing to count. Phase 4 needs this to free memory safely.
- **The race to get right:** a reader finds the view just as it is being replaced and released. So `tryRetain()` fails once the count is zero, and the reader looks again:

```java
ReadView pin() {
  while (true) {
    ReadView current = view;
    if (current.tryRetain()) return current;
  }
}
```
- **When things fail:** if the manifest's sync fails, nothing changes and the engine stops. If deleting an old file fails, count it and try again at the next open.
- **Tests:** `VersionSetTest`; `ReadViewTest`, which swaps the view in the gap; and 8 readers against constant swaps, ending with no open files.

### 1.17 Start from the list, and stop when saving fails · 4 days

This step puts the list to work. From now on, Shale starts by reading the list instead of searching its folder.

Shale also learns when to stop. If the disk fails to save something, Shale says so and takes no new data. You can still read what is there. If it carried on, it might lose more, and nobody would notice.

- **Start from:** M5 Step 7, §2.3, §2.4 and §2.6. Closes SH-01, SH-02 and SH-10.
- **First commit:** save a whole database made by today's engine as `golden/db/m4-layout/`.
- **Files:** `Recovery`, `WalReplay`, `FlushJob`, `EngineState`, `ReconcilingCursor`.
- **The three states:** open, failed, closed. A failed engine still answers reads but refuses writes until it is reopened. A closed one answers nothing, except cursors that were already open.
- **When a log write or its sync fails:** throw `StorageException`, keep the write out of the memtable, and fail the engine. The caller cannot know whether that write was saved. Never retry the sync: a second one can succeed even though the data was lost.
- **Old databases:** open once by listing the folder. Every table goes to level 0, with its file number as its run.
- **Tests:** `ShaleManifestRecoveryTest`, plus a failed append and a failed sync in each durability mode.
- **Then:** tag `m5-manifest`.

## Part D: prove it · 11 days

Now we try to break it. These tests are the proof that Shale can show the world. Every feature added later has to pass them too.

This is signature 1. Every later feature joins these tests, so write them to grow. Branches start with `m05/`.

### 1.18 Crash everywhere · 3 days

The test saves some data and cuts the (pretend) power the first time Shale changes anything on the disk. It starts Shale again and checks that everything Shale called "saved" is still there. Then it does it all again, and cuts the power at the second change. Then the third, and so on to the end.

There must be no holes either. If the tenth save is there after the crash, the nine before it must be there too.

- **Start from:** M5 Step 8, part 1.
- **The check:** number the writes and remember the contents after each. What comes back must equal the contents after some write *k*, and *k* is at least the last one acknowledged with SYNC or GROUP. That rules out lost writes and holes.
- **Files:** `CrashMatrixTest` and `CrashWorkload`, in `test/engine`.
- **Workloads:** the six in M5 Step 8, plus one that mixes `SYNC` and `NONE`. Run each with two kinds of loss: every unsynced folder change undone, and only creates and renames undone while deletes stay.
- **Also check each time:** `get` and `scan` agree, no key version appears twice, no file stays open, and a second reopen changes nothing.
- **Each workload proves it did its job.** One named "manifest rollover" checks that a rollover happened. 1.20 shows why.
- **It prints:** `crash states checked: N, workloads: 7, seeds: S`. The README quotes that line.
- **Crack page then:** the test also writes one row per crash, with its result. The page draws a second picture from those rows: one square for each moment when the power could fail.
- **On failure:** print the seed and the operation, then drop steps one at a time and print the shortest list that still fails.
- **Time:** one seed in CI, 20 on your computer. If CI passes 5 minutes, sample the operations and keep every workload.

### 1.19 Same work, different settings · 2 days

Shale has settings, such as how much data to keep in memory. A setting may make Shale faster or slower. It must never change an answer. So this test runs the same long list of random saves, deletes and lookups under every mix of settings. All the answers must agree.

- **Start from:** M5 Step 8, part 2.
- **Build:** one random list of puts, deletes, gets, scans, flushes and reopens, run under every setting. All results must match a `TreeMap` and each other.
- **Settings now:** a write buffer of 96 bytes or 4 MiB; skiplist or tree memtable; reopen never or every 40 steps. That is 8 runs. Each new option adds a choice, and past about 16 runs, pick pairs at random.
- **Files:** `MetamorphicTest` and `OperationGenerator`, which `EngineModelTest` then uses too. `Engine.open` takes a `Supplier<Memtable>` that only tests set.
- **Check the check:** `BuggyBackend` already plants bugs for the model test. Run it here and expect a failure.

### 1.20 When the disk fails, and when we make a mistake · 2 days

This step asks two questions.

1. **What if the disk says "I could not save that"?** Shale must stop taking new data. It must never say that this piece was saved.
2. **Would our tests notice a mistake of ours?** We remove one safety step at a time, on purpose. Each time, a test should raise the alarm. If none does, our tests have a blind spot, and now we know where.

**Part 1: a sync fails.** Fail each sync of the first crash workload in turn. That write is not acknowledged, later writes throw `EngineStateException`, reads still work, the sync is not retried, and the prefix check holds after a reopen.

**Part 2: a sync is forgotten.** Use `ignoreSync` to remove one sync at a time. The crash test must now fail. If it still passes, it is blind to that mistake.

| Sync removed | What should break |
| --- | --- |
| A new log's folder entry | Its writes vanish |
| A log record | That write vanishes |
| A table, before its rename | The manifest lists a damaged table |
| The folder, after a table's rename | The manifest lists a missing table |
| The manifest, before the old log is deleted | A whole flush vanishes |
| `CURRENT.tmp`, before its rename | `CURRENT` is empty or cut short |
| The folder, after `CURRENT` is renamed | `CURRENT` names a deleted manifest |

- **Tried on PR #5:** its crash test caught six of the seven. It missed the last because its rollover workload never rolls over: the manifest reaches 163 bytes and the limit is 200. With a limit of 100 it caught that one too.
- **One sync looks unnecessary.** Removing the sync of a new log's header broke nothing, because the first record's sync covers it. Drop it if your test agrees.
- **Files:** `FsyncFailureTest`, `MissingSyncTest`.

### 1.21 Really kill it · 2 days

So far, the disk was a pretend one. This test uses the real one. It starts a real program that saves numbers, kills it without warning, and checks that every number the program called "saved" is still there.

A test starts a second Java process that writes numbered keys and prints each number once it is saved. After a random count, the test kills it, reopens the database and compares.
- **Check:** every printed number is there, and the contents pass the prefix check. Run it with `SYNC` and with `NONE`. Both must pass, because the operating system keeps the log when only the process dies.
- **Limit:** this shows process death, not power loss. Say so in the class comment and the README.
- **Traps:** flush the child's output after every line, pass it the test classpath, and give it a deadline.
- **Files:** `KillNineTest`, `KillNineChild`, tagged `crash`, 20 kills per run.

### 1.22 Close Phase 1 · 2 days

Tidy up, write down what we learned, and publish the first public version, v0.5.0. The front page can then say, with numbers, which failures Shale survives.

- Move the fixed defects to the bug log's closed list, each with its commit and test.
- Write the M4.5 and M5 architecture pages and a one-page package map.
- Print the crash test's summary line in CI.
- Run PIT once on `coding`, `key`, `log` and the decoders. It plants small bugs and shows which ones no test notices. Nobody has checked that it supports Java 25. If it doesn't, skip it and say so.
- **README then:** drop the data-loss defects from "Limits", and add a table of each kind of failure, its test and its count.
- **Release:** `v0.5.0`.

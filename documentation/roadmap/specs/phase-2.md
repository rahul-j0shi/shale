# Phase 2: finish the engine

> Each step says what to do and why in plain words, then gives the details for whoever builds it.
> [What is next](../next.md) · [Words and codes](README.md)

**In short:** Shale can already save and find things. This phase makes it complete. Saving gets faster, old data is cleaned up by itself, several changes can be saved as one, and you can look at the data as it was at one moment. About 53.5 days of work.

**Finished when:** Shale runs for an hour under heavy use without filling the disk, and every test from Phase 1 also covers the new features.

## Part A: faster saving · 15.5 days

Before Shale says "saved", it waits until the data is really on the disk. This wait is called a sync. It is slow, and today every save does its own. It is like 16 people going to the same place in 16 taxis. One bus would do.

### 2.1 Measure first · 2.5 days

You cannot say that something got faster if you never timed it. This step times saving and finding as they are today, and writes the numbers down.

- **Start from:** M5.5 Steps 1 and 2. ADR-0014 first.
- **Build:** `WritePathBenchmark`, `ReadBenchmark`, `ReadFanOutBenchmark`, and the test that counts syncs. New types go in `dev.shale.engine`, not in `dev.shale` as the repo's plan says.
- **Done when:** `documentation/benchmarks/0001-baseline-before-m5-5.md` holds the hardware, JDK, options and results for 1, 4 and 16 threads.

### 2.2 One wait for many saves · 5 days

When several saves arrive at the same moment, Shale gathers them and writes them all. It waits for the disk once, then tells each of them "saved".

- **Start from:** M5.5 §2.1, §2.2, §2.5 and Step 3.
- **Files:** `engine/WriteQueue`, `WriteRequest`, `WriteResult`. `WritePath` becomes the loop of one thread, `shale-wal-writer`.
- **Rules:**
  - Only that thread touches the log, the sequence counter and the active memtable.
  - For each group: write to the log, sync if anyone asked, insert into the memtable, make it visible, then tell the callers.
  - Every accepted write gets an answer. Nobody is left waiting.
- **When things fail:** a failed write or sync, or any Java `Error`, fails that group and everything queued. The engine stops and nothing is retried. `close()` finishes accepted writes first.
- **Options:** `groupCommitMaxBytes` (1 MiB), `writeQueueMaxBytes` (64 MiB).
- **Test:** hold one sync open while N writers arrive. There must be exactly 2 syncs. No sleeping.

### 2.3 Write files in the background · 4 days

New data goes in the log, and also on the board in memory. When the board is full, Shale copies it into a file. This is called a flush. Today, the unlucky save that fills the board must wait for all of that work. After this step, Shale does it in the background while saving goes on.

If the background work falls too far behind, saving has to pause. Shale records every such pause, because Phase 4 studies them.

- **Start from:** M5.5 §2.3, §2.4, §2.6 and Step 4.
- **Files:** `FlushJob`, `WritePath`, `Engine`, a new `BackgroundWorker` (one thread, `shale-background`), and a public `EngineListener`:

```java
public interface EngineListener {
  default void onFlush(FlushEvent event) {}
  default void onStall(StallEvent event) {}            // cause, start, duration
  default void onCompaction(CompactionEvent event) {}  // from 2.8
}
```
- **Listener rules:** called after the event, on engine threads, with no lock held. If a listener throws, count it and carry on. It must never fail a write.
- **Stall rule:** if a switch is needed and `maxImmutableMemtables` (1) are already waiting, writes wait. Record each wait as a `StallEvent` with cause `MEMTABLE`, because Phase 4 studies these.
- **When things fail:** a failed flush stops the engine and wakes waiting writers. Closing before a flush finishes is safe, because its log is still there.
- **Test:** `BackgroundFlushTest`, run by hand with a `ManualExecutor`, including a listener that throws.

### 2.4 Test it with many at once · 4 days

Parts that work well alone can still trip over each other. In this test, 16 parts of a program save things while 4 others look things up. All of it happens at the same time, with crashes in between. Then it repeats the timing from step 2.1 to see whether the new way really is faster.

- **Start from:** M5.5 Steps 5 and 6.
- **Build:** 16 writers with 4 readers; a crash workload with grouped writes; and `maxImmutableMemtables` of 1 and 4 in the settings test.
- **Trap:** with many writers, put the writes in order by sequence number, not by when `put` returned.
- **Measure again** as `0002-after-m5-5.md`. If 16 `SYNC` writers are not faster, say so and say why.
- **README then:** add group commit and background flush to "How it works", and drop "Writes wait" from the limits.
- **Then:** tag `m5.5-write-path`.

## Part B: automatic tidying, with a dial · 21 days

Files pile up over time. Finding gets slower, and old data takes up space. The cure is to merge files now and then, which is called compaction. But how often?

- **Merge often:** finding is quick, but Shale rewrites the same data again and again.
- **Merge rarely:** saving is cheap, but finding means looking in more places.

Most engines choose one for you. Shale gets a setting that works like a dial, so you can choose for yourself. Its short name is W.

| W | The level is | Runs that trigger a merge | Next level is larger by |
| --- | --- | --- | --- |
| below 0, such as −8 | leveled | 2 | 2 − W, so 10 times |
| 0 | in between | 2 | 2 times |
| above 0, such as 2 | tiered | 2 + W, so 4 | 2 + W, so 4 times |

The default is −8 everywhere, as in LevelDB. `ShaleOptions.scalingParameters` takes a list, and its last value repeats for the deeper levels.

### 2.5 Keep files in layers · 4 days

Files are kept in layers, like drawers in a cabinet. New files go in the top drawer. When files are merged, the result moves down a drawer. So the top is newest and the bottom is oldest.

Each file covers a stretch of the alphabet, such as A to F. Looking for Asha, Shale can skip a file that covers M to R.

- **Start from:** M6 §2.2 and Step 2. ADR-0015 first, with the dial, the two rejected strategies and the prototype's numbers. Closes SH-17.
- **Files:** `manifest/Version`, a new `manifest/SortedRun`, `engine/ReadPath`, `ShaleOptions`.
- **Shape:** 7 levels. Each holds runs, newest first by run number. Each run holds files in key order that do not overlap.
- **How `get` looks:** memtables, then each level, then each run. A binary search finds the one file per run that could hold the key. Stop at the first match.
- **How `scan` looks:** open only files whose keys meet the range asked for.
- **Rule:** a newer version is never found after an older one. A shallower level is always newer.
- **When things fail:** a run that overlaps itself is corruption, and it is caught at open.
- **Tests:** `VersionLevelsTest`, `LookupOrderTest`, `RangeSelectionTest`. Include a tiered level whose older run has the larger largest sequence number (see 1.15).

### 2.6 Merge files safely · 4 days

A merge throws away what is no longer needed. The danger is throwing away too much.

Say you deleted Asha's number. Shale keeps a note that says "Asha: deleted". An older file may still hold her number. If a merge drops the note while that older file is still around, the deleted number comes back. This step makes sure that it can't.

- **Start from:** M6 §2.5 and Step 3.
- **Files:** `compaction/Compaction`, `CompactionJob`, `iterator/ConcatenatingIterator`.
- **What a merge may drop:**
  - *An old version*, once every snapshot can already see a newer one.
  - *A tombstone*, once two things hold: every snapshot can see it or something newer, and no older value for its key is left anywhere. Check the deeper levels **and the other runs of the output level**.
- **Why that last check:** the repo's plan leaves it out. In the prototype, deleted keys came back in 321 of 400 histories. With it, none did.
- **Where to cut output files:** at `targetFileSizeBytes`. In a leveled level, also when a file would overlap more than 10 times that size in the level below it. Never between two versions of one key.
- **Run number of the output:** join the run already in a leveled level. Otherwise all the outputs share one new run.
- **When things fail:** delete the partial outputs, keep the inputs and stop the engine. After a crash, the next open deletes the leftovers.
- **Test:** `CompactionJobTest`, including a tombstone whose old value sits in another run of the output level.

### 2.7 Choose what to merge · 3 days

Many files may be waiting. Which should be merged first? This step sets a few simple rules, such as "when the top drawer holds four sheets, merge them". In the same situation, Shale always makes the same choice, so a test can check it.

- **Replaces:** M6 §2.1, §2.3, §2.4 and Steps 4 and 6.
- **File:** `compaction/CompactionPicker`. It is a pure function: the same files and options always give the same choice.
- **Rules, in order:**
  1. Level 1 or deeper has reached its run limit: merge all of that level into the next. If several have, take the deepest, so there is room before more arrives. The default settings never get here.
  2. Level 0 has 4 runs (`l0CompactionTrigger`): merge all of it into level 1.
  3. A leveled level is over its size: take the one most over, the shallower on a tie. If the next level is leveled, move one file, taking turns through the keys. If it is tiered, move the whole level as one run.
- **Sizes:** level 1 holds 10 MiB (`maxBytesForLevelBase`). Each next level is larger by the last column of the table above.
- **What joins from the next level:** every overlapping file if it is leveled, none if it is tiered.
- **The last level is always leveled,** so old data has one place to settle.
- **Shortcut:** if nothing overlaps, move the file in the manifest and rewrite nothing.
- **W can change at any open.** Rule 1 handles a level that now has too many runs.
- **Tests:** one hand-made case per rule and tie. Then 400 random histories with random and changing W, compared with a map, as `w-dial-picker.py` does. The prototype models the idea, so this test is what checks the Java code.

### 2.8 Merge without holding up saving · 4 days

A big merge can take a long time. Meanwhile the board can fill up, and then saving would have to stop. So during a merge, Shale keeps checking whether the board is full. If it is, Shale first copies it into a file, and then carries on with the merge.

- **Start from:** M6 §2.6 and §2.7.
- **Files:** `BackgroundWorker`, `WritePath`, `Shale.flush`, `Shale.compactRange`.
- **Rule:** flush first, always. With one background thread, a flush could wait for a long merge. So `CompactionJob` checks a flag between entries, runs a waiting flush, and then carries on. LevelDB does the same.
- **Why it is safe:** the flush only adds a level 0 file. The merge names only its own inputs, and nothing else may delete those.
- **Level 0 limit:** writes wait at 12 runs (`l0StopWritesTrigger`), recorded as a stall with cause `LEVEL0`.
- **Known limit:** a long tiered merge can still delay level 0. 4.1 measures how much.
- **Test:** `CompactionSchedulingTest`: a memtable that fills during a merge is flushed before the merge ends, an old cursor keeps its files, and `compactRange` leaves no tombstones.

### 2.9 Count the hidden work · 2 days

You save one page, but Shale may write ten, because merges copy the same data again and again. This step counts that hidden work: the extra writing, the extra looking, and the extra space on the disk. Then anyone can see in numbers what the dial does.

- **Start from:** M6 §2.8 and Step 5. Counts the extra bytes written, read and stored.
- **Change:** a tiered level owes work only when it is at its run limit. Then it owes all its bytes.
- **Tests:** a small case with every counter worked out by hand in the comments. A leveled tree with ratio 10 should use about 1.11 times its data.

### 2.10 Run it hard for an hour · 4 days

We run all the crash tests from Phase 1 again, this time while Shale is merging files. Then we use Shale heavily for an hour. The disk must not keep filling up, and every answer must stay right.

- **Start from:** M6 Steps 7 and 8.
- **Build:**
  - Crash at every operation of a leveled merge, a tiered merge, and a flush inside a merge.
  - Add `compact` to the random operations, and W lists `[−8]`, `[2]`, `[2, −8]` and `[0]` to the settings.
  - `SoakTest`: 60 minutes of load, compared with a map every 10,000 operations. Open files equal live files, and level 0 stays under its limit. CI runs a shorter one each night.
- **Report:** write, read and space cost for the four W lists.
- **README then:** "Disk use only grows" leaves the limits, and the diagram gains levels.
- **Then:** tag `m6-compaction`.

## Part C: batches, snapshots and hints · 17 days

These are the last features that Shale needs to be a complete engine.

### 2.11 Several writes as one · 4 days

Moving money takes two changes: less in one account, more in another. If the power fails between the two, money disappears. This step teaches Shale to treat several changes as one. That is called a batch. After a crash, either all of them are there or none.

- **Start from:** M7 §2.3 and Step 2. ADR-0016 first.
- **Format:** WAL v3 on v2 framing. A record is the first sequence number (8 bytes), a count (4), then each entry's type, key and value. v1 and v2 stay readable.
- **Files:** `WriteBatch` (public), `wal/WriteBatchCodec`, `WalFormat`, `WalReplay`.
- **Rule:** one batch lives in one memtable, so the memtable switches only between groups.
- **When things fail:** a length or count that runs past the record is corruption. A batch cut short at the end of the log is dropped whole.
- **Tests:** a golden file, every bit flipped, and a cut at every byte of a log with three batches.

### 2.12 The command for saving a batch · 2 days

This step adds the command that programs use to save a batch. It also sets limits on size. A batch that is too large is refused before any of it is written.

- **Start from:** M7 §2.1 and Step 3.
- **API:** `void write(WriteBatch batch, Durability durability)`. `put` and `delete` become batches of one.
- **Limits:** key 16 KiB, value 16 MiB, batch 32 MiB. Above that, throw `IllegalArgumentException` before writing anything.
- **Rule:** the batch is copied during the call, so the caller can reuse it at once.
- **Test:** `WriteBatchTest`, including one byte over each limit.

Two parts of the repo's M7 wait for the SQL layer, their only user: `writeAsync` and `OperationStats`.

### 2.13 See one moment in time · 4 days

You are printing all your contacts while someone else edits them. You want the list as it was when you pressed Print. A snapshot gives you that.

It is simpler than it sounds. Shale gives every change a number, and the numbers only go up. A snapshot is one of those numbers: "show me nothing newer than change 500". One thing makes it hard. A merge throws old entries away, but a snapshot may still need one of them. So a merge has to check before it throws anything away.

- **Start from:** M7 §2.4 and Step 4. Closes SH-03.
- **API:** `Snapshot snapshot()`, `get(key, snapshot)`, `scan(from, to, snapshot)`.
- **Files:** `Snapshot`, `engine/SnapshotRegistry`, `ReadPath`, `ReconcilingCursor`, `CompactionJob`.
- **Rule 1, normal reads:** take the read view first, then the sequence number. The other way round, a compaction in between can delete the version that number needs.
- **Rule 2, snapshots:** read the number and register it under one lock. Compaction asks for the oldest snapshot under the same lock.
- **Tests:** `SnapshotTest`, plus one test per rule that runs a whole compaction in the gap. Each must fail when its rule is reversed. Both were found by reasoning, so these tests are the first real proof.
- **When things go wrong:** a snapshot that is never closed keeps old data on disk. A `Cleaner` logs where it was made. Nothing depends on that for correctness.

### 2.14 Skip files that cannot help · 5 days

Looking in a file takes time, even just to learn that Asha isn't in it. So Shale keeps a small hint for each file. The hint gives one of two answers: "Asha is definitely not in here" or "Asha may be in here". After the first, Shale skips the file. After the second, it looks. This kind of hint is called a bloom filter.

A good hint seldom sends Shale to a file in vain, but it takes up more memory. For a small file, even a very good hint is small. So small files get the best hints.

- **Start from:** M7 §3 and Steps 6 and 7 for the filter itself. The sizing is new. ADR-0017 first.
- **Format:** SSTable v2 adds a filter block. v1 tables stay readable and are always checked.
- **Files:** `filter/Hash`, `BloomFilter`, `BloomFilterBuilder`, `BloomBudget`, `SSTableWriter`, `SSTableReader`.
- **Sizing:** a run of size N gets

```latex
b_i = c - \frac{\ln N_i}{\ln^2 2}
```
- Choose `c` so the average over all keys is `bloomBitsPerKey` (10). If a result is below 0, make it 0 and solve again for the rest.
- **Use file size for N.** Only the ratio between runs matters, and the manifest already has sizes.
- **When:** at the moment a table is written. Older tables keep theirs until compaction rewrites them.

| Run sizes | Bits per key | Wasted reads per missing key | With 10 bits everywhere |
| --- | --- | --- | --- |
| 1, 10, 100 | 19.07, 14.27, 9.48 | 0.0117 | 0.0246 |
| 1, 10, 100, 1000 | 23.85, 19.05, 14.26, 9.47 | 0.0117 | 0.0328 |
| 1, 4, 16, 64 | 17.74, 14.85, 11.97, 9.08 | 0.0169 | 0.0328 |

- **Rule:** a filter may say "maybe" wrongly. It must never say "no" wrongly. Test that on random sets of keys.
- **Other tests:** LevelDB's hash examples; an error rate within 15% of theory at 5, 10 and 15 bits; the table above; and a missing key across 5 tables that reads no data blocks.

### 2.15 Close Phase 2 · 2 days

All the new features go through every test together. Then Shale v0.8.0 is published.

- **Start from:** M7 Step 8.
- Add batches and snapshots to the model, settings and crash tests, and `bloomBitsPerKey` of 0 and 10 to the settings.
- Run the 1-hour soak with everything on.
- In the changelog, list each number with the command that made it.
- **README then:** show batches, snapshots and filters in the example code.
- **Release:** `v0.8.0`.

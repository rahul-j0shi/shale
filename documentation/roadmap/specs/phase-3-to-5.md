# Phases 3 to 5: measure, explore, show

> Each step says what to do and why in plain words, then gives the details for whoever builds it.
> [What is next](../next.md) · [Words and codes](README.md)

**In short:** find out how good Shale is, try some ideas from recent research, then show the results. About 47.5 days of work.

These steps are shorter than the earlier ones. Each depends on a result that we don't have yet, so the details may still change.

## Phase 3: measure · 12.5 days

**Finished when:** each question has one chart. Each chart says how it was made: on which computer, with which version of Java (the language Shale is written in), how often we repeated the test, and how much the results varied.

### 3.1 Give every engine the same work · 4 days

To compare engines fairly, each one must do the same work. This step builds a program that gives any engine the same list of saves and lookups, and times it.

- **Start from:** M8 §2.1 to §2.3, Steps 2 and 3.
- **Add:** YCSB A to F, the standard set of database workloads. Run them with keys chosen evenly and with a few popular keys (Zipfian, 0.99). Run each point 5 times.
- **Keep in the repo:** one summary CSV per experiment and the script that draws its chart. Leave out the raw logs.
- **Tests:** percentiles checked against a sorted list, and the same seed gives the same keys.

### 3.2 Measure waiting honestly · 2 days

Imagine that you test a shop by sending in a customer only after the last one leaves. The till breaks for ten minutes. You send nobody else in during that time, so your notes show only one unhappy customer. On a real day, there would have been a long queue.

Many speed tests make this mistake. Ours keeps sending work at a steady pace, whether or not Shale is ready, just as real customers keep coming. So every wait is counted.

- **Build:** find the top speed first. Then send writes at 95% of it, on a fixed timetable. Count each delay from when the write was **due**, not from when it was sent.
- **Check the check:** use a fake store that pauses for 1 second in every 10. The normal test should hide most of the pause and the new one should show it. If not, fix the test before measuring anything.

### 3.3 Something to compare with · 2.5 days

A number means little on its own. So Shale is compared with two other engines: RocksDB, which is widely used, and H2 MVStore, which is written in Java like Shale.

This step also tries the crack attack on two well-known engines, LevelDB and RocksDB. We publish exactly how, so that anyone can check it.

- **Start from:** M8 §2.4 and Step 4, for RocksDB. Add H2 MVStore, which is also pure Java. ADR-0027 first. Both live in `shale-bench` only, and `verifyModuleGraph` keeps them out of releases.
- **Trap:** each store has its own idea of "saved". Write down which call makes a write durable, and count the real syncs with `strace` on Linux.
- **The attack on others:** start from `compare/` in the prototype (see 0.7). Use a fixed version of each database, and only settings that their documents describe. Test the default setting and each strict one. Keep the script in the repo, so that one command repeats it.
- **Rule:** repeat a surprising result, and find its cause, before you publish it.

### 3.4 Eight experiments · 4 days

Eight questions get one chart each. For example: what does turning the dial change? How much does it help when saves share one wait? Shale will probably be slower than RocksDB. The useful part is showing exactly why.

- **Start from:** M8 §2.5, E1 to E8.
- **Change:** E1 compares W settings: `[−8]`, `[−4]`, `[0]`, `[2]`, `[4]` and `[2, −8]`. Write experiments use the method from 3.2.
- **SH-12 closes here:** E8 measures how much memory recovery needs. Then decide: keep, change or wait.
- **You need:** a real machine with an NVMe drive, named in the results. Cloud and CI numbers do not count.
- **README then:** add "How it performs", with three charts, the hardware, and where RocksDB wins and why.

## Phase 4: ideas from research · 25 days

Researchers publish their ideas in papers. This phase tries some of those ideas on Shale.

**Finished when:** each idea has been tried, measured and written up, even if it did not work. The front page gets a table called "Research, tested", with one line for each idea. Our numbers will differ from the papers', because our computer and our engine are different. So we check for the same pattern, such as "the waits get shorter".

### 4.1 Predict the pauses · 5 days

Sometimes saving has to pause because the work in the background has fallen behind. A 2026 paper gives a formula that predicts how often this happens. It was made for RocksDB. We check whether it is right for Shale too.

- **Waits for:** stall, flush and compaction times from Phase 3.
- **Question:** does DiaLSM's formula, made for RocksDB, also predict stalls in a Java engine?
- **Build:** write the paper's two formulas down, for memtable and level 0 stalls, and match each symbol to a Shale counter. Only then write code. Compare predicted and measured stalls for several memtable sizes and level 0 limits. Include 8 KiB values, where the paper saw the most stalls.
- **Not covered:** the paper's third kind of stall. Shale has no limit that causes it.
- **Done when:** there is one chart and one error figure. A bad match is also a result, if you can say which assumption fails.

### 4.2 Slow down before stopping · 5 days

On a busy road, traffic flows better when everyone slows down a little than when everyone keeps stopping. This step tries the same. When the background work starts to fall behind, Shale slows saving a little, so that it has to stop less often. We measure whether the longest waits get shorter, and what that costs.

- **Waits for:** 4.1, and a real level 0 stall problem in 3.4. If stalls are rare at 95% load, write that up and skip this.
- **Build:** a small controller in the writer thread. It watches level 0 runs and waiting memtables, and adds a delay of at most 10 ms per group (a PID controller). Off by default. ADR-0028 first.
- **Rules:** many short delays, never one long pause. It uses the injected `Clock`. When it is off, the write path does not change.
- **Judge by:** p99.9 write delay at 95% load, and the throughput it costs. Report both.

### 4.3 Keep data out of the cleaner's way · 10 days

Java has a built-in cleaner that throws out things in memory that are no longer needed. To find them, it must look through what is there, and now and then it makes the whole program wait. Shale keeps a lot in memory, so it gives the cleaner a lot to look at.

This step moves Shale's data to a part of memory where the cleaner does not look. Shale tidies that part itself. Then we measure how much shorter the waits are.

- **Waits for:** E7, which shows how much of the delay comes from garbage collection. If it is little, finish anyway and say so.
- **Build:** `ArenaMemtable`, the same skiplist in a shared `Arena`. Nodes are offsets into 1 MiB blocks, not objects. Links are written with release and read with acquire. ADR-0029 first.
- **The hard part:** freeing the memory. It goes when the last `ReadView` using it goes (1.16).
- **API:** `MemtableKind` becomes a public option. The normal skiplist stays the default until numbers say otherwise.
- **Tests:** `MemtableContract`, the thread tests, a third memtable in the settings test, and a cursor held open across a flush, which must never read freed memory.

### 4.4 Better hints for busy files · 3 days

Step 2.14 gives each file a hint, and small files get the best ones. But Shale has to look in some files far more often than in others. This step counts how often. When a busy file is merged, the new file gets a better hint. A 2026 paper says that this simple way works almost as well as more complicated ones. We check that.

- **Question:** if filters change size only when a table is rewritten, is most of the benefit kept, as the log-law paper says?
- **Build:** each table counts the lookups that reach it. When it is rewritten, busy tables get more bits. The counts live in memory and restart at each open.
- **Judge by:** wasted reads for the same memory, with equal, Monkey and re-sized filters, on even and on uneven lookups.

### 4.5 Read bigger pieces · 2 days

A merge reads its files in many small pieces, and every trip to the disk costs time. This step reads bigger pieces and measures whether that helps.

- **Question:** does compaction get faster when it reads 1 MiB at a time instead of one block?
- **Judge by:** one before-and-after chart, with the number of read calls. If it is no faster, keep the simple code and publish that.

## Phase 5: show it · 10 days

**Finished when:** a stranger can download Shale, get it running, try the crack page and check every number on the front page.

### 5.1 A live view · 3 days

The crack page shows where Shale can break. Now it also shows Shale at work. In this picture, each saved file is a layer of rock. New layers pile up, and saving slows down and stops. Then a merge presses the layers together and clears the way.

- **Build:** a third picture on the crack page, in `shale-cracks`. It runs a workload, listens with `EngineListener`, and draws the memtable filling, the size of each level, and stalls. Show stalls as data arriving faster than it drains.
- **When:** any time after Phase 2, because it needs flushes and merges in the background.
- **Still no server:** the page replays a recorded run, so that every visitor sees the same thing.
- **README then:** add a short recording below the crack picture: a burst of writes, a stall, and compaction clearing it.

### 5.2 A crash demo · 1 day

On the crack page, a visitor picks the moment when the power fails. Shale starts again, and the page shows that everything Shale called "saved" is still there.

A web page cannot cut real power, so that power cut is a pretend one. That is why there is also a command for your own computer. It saves data, kills the real program in the middle, starts it again and counts what came back.

- **On the page:** make the second picture (1.18) something to press. A tap on a square replays that crash with the pretend disk from 1.13.
- **The command:** `scripts/crash-demo.sh` writes, kills the process, reopens and prints "N acknowledged, N recovered". It reuses the child program and the stated limit from 1.21.

### 5.3 A guide for running it · 1.5 days

A short guide explains how to set Shale up, back it up and choose its settings. Next to each suggested setting is a link to the test behind it.

- **Start from:** M8 Step 7. Backup means: close, copy the folder, open. Each size and default links to the experiment behind it. Say what v1.0.0 promises about the API and old files.

### 5.4 Write it up · 4 days

The front page gets three numbers that sum up what Shale can do. Each big question gets a short article: what we asked, what we built and what happened.

- **Build:** three headline numbers in the README, a results page, and one article of 1,000 to 1,500 words per signature: the claim, what Shale built, the test, the result, and what differed.
- **Rule:** every number links to its CSV and its command.

### 5.5 Release v1.0.0 · 0.5 day

Version 1.0.0 goes out. From then on, Shale makes a promise: a program that works with 1.0.0 also works with 1.1, 1.2 and so on. Files saved by any version since 0.5.0 still open.

- Tag `v1.0.0`, not `shale-1.0` as the repo planned, with the jar and sources attached. Maven Central needs an account and signing keys in your name, so that stays your call.

## After v1.0.0, if you want more

| Idea | What it would add |
| --- | --- |
| Back up while running | Copy the data safely without stopping Shale |
| A deadline for deletes | A promise that deleted data is really gone within, say, a week |
| Several small engines in one | Fewer pauses, because the work is shared between several small engines |
| A database on top | Ask questions in SQL, the common language of databases |

- **Back up while running:** M8 §2.6 and Step 6 already describe it in full.
- **A deadline for deletes:** about 5 days, from [Lethe](https://arxiv.org/pdf/2006.04777v2). Compaction picks files whose oldest tombstone is too old. Needs one more manifest field.
- **Several small engines in one:** DiaLSM's idea, 4 to 6 weeks. Only if 4.1 shows that pauses remain.
- **A database on top:** D1 to D7, in `roadmap/later/`.

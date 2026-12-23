# Shale

[![build](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml/badge.svg)](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml)
[![license](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

**Shale is software that remembers things for other programs. Its most important job is to never lose them.**

A contacts app, for example, could hand Shale a name and a phone number, and ask for the number again
later. Shale keeps both on the computer's disk. Software like this is called a storage engine. Most
people never see one, but nearly every app and website that stores information relies on one.

There are good storage engines already, but the well-known ones are large, so it is hard to see how they
work. Shale exists to show it. It is small enough for one person to read all of it: about 2,000 lines,
written from scratch in the programming language Java.

**For programmers:** Shale is a log-structured merge (LSM) storage engine in Java 25, with no runtime
dependencies. It belongs to the same family as LevelDB and RocksDB.

> **Not ready for real data yet.** Shale can save things, find them, and get them back after a program
> crashes. But it has [12 known faults](documentation/bug-log.md#open-defects), and two of them can lose
> saved data without a warning. Fixing them comes next.

## How it works

Picture a clerk who keeps phone numbers on paper.

1. **Write it down first.** Each new number goes on the next line of a notebook. In Shale, the notebook is
   a file on the disk, called the **log**.
2. **Keep it handy.** The number also goes on a board, in alphabetical order, where it is quick to find.
   In Shale, the board is in the computer's memory. It is called the **memtable**.
3. **File it.** When the board is full, everything on it is copied to a sheet, and the sheet is filed. Now
   the old notebook pages can be thrown away. In Shale, the sheet is another file on the disk, called a
   **table**. It is never changed again.
4. **Look for the newest first.** To find a number, look at the board, then at the newest sheet, then at
   the older ones. Stop at the first match.

If a number changes, the clerk does not touch the old sheets. The new number goes in the notebook and on
the board. It is the newest, so it is found first. Deleting works the same way: the clerk writes a note
that says "deleted".

```mermaid
flowchart LR
  save["you save<br/>a number"] -->|"1. write it down"| log["log<br/>(notebook)"]
  save -->|"2. keep it handy"| mem["memtable<br/>(board)"]
  mem -->|"3. file it when full"| tables["tables<br/>(sheets)"]
  find["you look<br/>for a number"] -->|"4. look here first"| mem
  find -->|"then here"| tables
```

Why write everything twice? A computer's memory goes blank when the power fails or the program crashes, so
the board is wiped. The disk keeps what is on it. So Shale reads the notebook and fills the board again.

The [architecture pages](documentation/architecture/README.md) explain each part in detail, for
programmers. The [decision records](documentation/adr/README.md) say why Shale is built this way.

## How it is tested

161 tests run every time the code changes. Each row covers one thing that can go wrong.

| What goes wrong | What the test does |
|---|---|
| **A crash in the middle of saving** | Cuts off the end of the log, as a crash would, at every possible point. Every entry that was complete before the cut must come back. |
| **A damaged table** | Damages one spot in a small table and checks what happens. Then the next spot, until every spot has had its turn. Shale must notice the damage, or still give the right answers. Some kinds of damage still slip through, and they are among the known faults. |
| **Stopping and starting** | Saves, deletes and looks things up thousands of times at random, with restarts in between. Every answer is checked. |
| **Many things happening at once** | Four parts of one program save things while four others look things up. |
| **A new version that cannot read old files** | Opens files that were saved earlier and kept for this test. |
| **A power cut, a full or broken disk, a program that is killed, a damaged log** | **Not tested yet.** This comes next. |

## What it cannot do yet

- **It never cleans up old sheets.** Numbers that were changed or deleted stay on them. So Shale uses more
  and more space, and gets slower at finding things.
- **A power cut can still lose data.** A folder has a list of the files in it. When Shale makes a new file,
  it does not check that the file is on that list. If the power fails at that moment, the file can be gone.
- **Two programs must not use the same Shale files at once.** Nothing stops them yet, and they would
  damage each other's data.
- **Saving sometimes has to wait,** while a full board is being filed.
- **It cannot save several changes as a package,** where either all of them are saved or none.
- **It cannot show the data as it was earlier,** for example just before a change.
- **Nobody has measured its speed.**

The [full list](documentation/guides/embedding-shale.md#10-current-limitations--read-before-relying-on-it)
says when each of these will change.

## What comes next

1. **Make it safe.** Fix the known faults. Then crash Shale on purpose at every possible moment, and check
   that nothing is lost.
2. **Finish it.** Clean up old data automatically, make saving faster, and save several changes as a package.
3. **Measure it.** Compare its speed with RocksDB, a well-known storage engine, and publish the results.
4. **Study it.** Find out why saving sometimes has to wait, and how much Java slows it down.

The [plan](documentation/roadmap/completion-plan.md) has the details. The [changelog](CHANGELOG.md) lists
what is finished.

---

# For programmers

## Try it

You need `git` and `curl` on Linux x64. On macOS or ARM, install a JDK 25, set `JAVA_HOME`, and skip
the second line.

```bash
git clone https://github.com/rahul-j0shi/shale.git && cd shale
./scripts/bootstrap.sh && source scripts/env.sh   # a checksum-verified JDK 25, inside the repo
./gradlew :shale-core:jar
jshell --class-path shale-core/build/libs/shale-core-0.0.1-SNAPSHOT.jar scripts/try-shale.jsh
```

The script writes, reads, deletes, scans and reopens a small database, then leaves you at a prompt with
`db` open.

## Use it

```java
try (Shale db = Shale.open(Path.of("data"), Clock.system(), Metrics.NOOP)) {
  db.put(key, value, Durability.SYNC);        // returns after the log record is fsynced
  byte[] found = db.get(key);                 // null if absent or deleted
  db.delete(key, Durability.SYNC);
  try (Cursor cursor = db.scan(from, to)) {   // [from, to) in key order; null means unbounded
    for (; cursor.isValid(); cursor.next()) {
      process(cursor.key(), cursor.value());
    }
  }
}
```

You choose how safe each write is. `SYNC` returns once the write is on disk. `NONE` returns once the
operating system has it. That is faster, and it survives a crash of your program but not of the machine.
The [embedding guide](documentation/guides/embedding-shale.md) covers setup, threads, errors and metrics.

## Read the code

Shale is a log-structured merge (LSM) engine, like LevelDB and RocksDB, with no runtime dependencies.
Start in [`shale-core/src/main/java/dev/shale`](shale-core/src/main/java/dev/shale), in this order.

| File | What it shows |
|---|---|
| `internal/key/InternalKey.java` | how a key, its version and a deletion fit in one sortable string of bytes |
| `wal/WalWriter.java`, `wal/WalReader.java` | how a write is made safe, and how a cut-off one is recognised |
| `memtable/SkiplistMemtable.java` | how readers need no lock beside a writer |
| `sstable/BlockBuilder.java`, `sstable/Block.java` | how keys are packed, and found again by binary search |
| `iterator/MergingIterator.java`, `iterator/ReconcilingCursor.java` | how many sorted sources read as one |
| `Shale.java` | how the parts fit together |

The exact bytes are in [`wal/format.md`](shale-core/src/main/java/dev/shale/wal/format.md) and
[`sstable/format.md`](shale-core/src/main/java/dev/shale/sstable/format.md), each with a worked example.
Every line that makes data safe is marked, so `grep -rn "DURABILITY:" shale-core/src/main` finds them all.
The designs follow LevelDB and *Database Internals* (Petrov, 2019), and each core class links its source.

## Contribute

`./gradlew build crashTest` runs every check. See [CONTRIBUTING.md](CONTRIBUTING.md).

Licensed under [Apache 2.0](LICENSE).

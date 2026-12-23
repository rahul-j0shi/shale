# Shale

[![build](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml/badge.svg)](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml)
[![license](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

**Shale is a storage engine written from scratch in Java 25.** It is a library that keeps keys and
values in a directory on disk, in key order, and gets them back after a crash. It belongs to the same
family as LevelDB and RocksDB: log-structured merge (LSM) engines.

Everything that matters is written here, with no runtime dependencies, in about 2,000 lines of code that
you can read from end to end.

> **Status: in development. Do not trust it with real data yet.**
> Writing, reading and crash recovery work. The [bug log](documentation/bug-log.md#open-defects) lists
> 12 open defects. In two of them, one flipped bit in a log header can lose saved writes. Fixing those
> comes next.

## How it works

An LSM engine never changes a file. It writes new ones, and reads look at the newest first.

```mermaid
flowchart LR
  put["put / delete"] -->|"1 append, sync"| wal["write-ahead log"]
  put -->|"2 insert"| mem["memtable<br/>(skiplist)"]
  mem -->|"full: flush"| sst["SSTables<br/>(immutable, sorted)"]
  sst -.->|"table is durable: delete its log"| wal
  get["get"] -->|"newest first,<br/>stop at first match"| mem
  get --> sst
  scan["scan"] --> merge["heap merge +<br/>newest version wins"]
  merge --> mem
  merge --> sst
```

| Part | What it does |
|---|---|
| **Write-ahead log** | Every write is added to the end of this file first, with a checksum. |
| **Memtable** | A sorted list in memory, a skiplist. One thread writes while others read without locks. |
| **SSTable** | A sorted file that never changes. A full memtable is written out as one. |
| **Merge** | A scan reads all sources together, keeps the newest version of each key and hides deleted ones. |
| **Recovery** | `open` replays the log. It drops a last record that a crash cut short, and stops if anything else is damaged. |

Two orders keep data safe. The log is written before the memtable, and a new table is safe on disk before
its log is deleted. Each line that makes data safe is marked, so
`grep -rn "DURABILITY:" shale-core/src/main` finds them all.

The [architecture pages](documentation/architecture/README.md) go through each part with diagrams, and
the [decision records](documentation/adr/README.md) say what was rejected and why.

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
operating system has it, which is faster and survives a crash of your program, but not of the machine. The
[embedding guide](documentation/guides/embedding-shale.md) covers setup, threads, errors and metrics.

## How it is tested

161 tests run on every pull request and every push to `main`. Each row covers one kind of failure and
says nothing about the others.

| What goes wrong | How it is tested |
|---|---|
| **A crash cuts the log short** | Cut the log at every byte. Exactly the complete records must come back. |
| **A table is damaged** | Change every byte of a small table in turn. Each change must be detected or harmless. |
| **The program restarts** | Run thousands of random operations, with restarts, and compare with a `TreeMap`. |
| **Threads collide** | Run four writers and four readers together. |
| **The file format changes by accident** | Old example files must still give the same contents. |
| **Power loss, failed syncs, `kill -9`, a damaged log** | **Not tested yet.** |

## Limits

- **Disk use only grows,** and reads slow down as tables pile up. Old and deleted data is never removed.
- **A power cut can lose `SYNC` writes.** Files are synced, but the directory that lists them is not.
- **Only one process may use a directory.** Nothing stops a second one, and it would do damage.
- **Writes wait** while a full memtable is written to disk.
- **There are no atomic multi-key writes and no snapshots.** A scan may see writes made after it began.
- **Nothing has been measured,** so there are no performance numbers.

The [full list](documentation/guides/embedding-shale.md#10-current-limitations--read-before-relying-on-it)
says when each one goes away.

## What comes next

1. **Make it trustworthy:** fix the defects, then crash it at every file operation and check what survives.
2. **Finish it:** clean up old data in the background, share syncs between writers, and add filters,
   batches and snapshots.
3. **Measure it** beside RocksDB, with the setup and results published.
4. **Study it:** why writes stall, and what Java's garbage collector costs.

The [plan](documentation/roadmap/completion-plan.md) has the detail, and the [changelog](CHANGELOG.md)
has what is done.

## Read the code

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
The designs follow LevelDB and *Database Internals* (Petrov, 2019), and each core class links its source.

## Contribute

`./gradlew build crashTest` runs every check. See [CONTRIBUTING.md](CONTRIBUTING.md).

Licensed under [Apache 2.0](LICENSE).

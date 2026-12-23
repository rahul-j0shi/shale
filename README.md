# Shale

[![build](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml/badge.svg)](https://github.com/rahul-j0shi/shale/actions/workflows/build.yml)
[![license](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

**Shale is a log-structured merge (LSM) storage engine written from scratch in Java 25, with no
runtime dependencies.** It is an embeddable library: an ordered map of byte keys to byte values,
kept in a directory on disk, in the family of LevelDB and RocksDB. The write-ahead log, the
skiplist, the table format and the merge are all implemented here, in about 2,000 lines of code
that can be read end to end.

> **Status: in development, not for production.**
> The write path, tables, merged reads and crash recovery work. Compaction, bloom filters,
> snapshots and benchmarks are not built yet. The
> [bug log](documentation/bug-log.md#open-defects) lists 12 open defects, and two of them can lose
> acknowledged writes after a one-bit fault in a log header. Fixing those comes next.

## What works today

| Part | How it works |
|---|---|
| **Write-ahead log** | 32 KiB blocks of checksummed fragments, as in LevelDB. Each write chooses its durability. |
| **Memtable** | A skiplist with one writer and lock-free readers. |
| **SSTables** | 4 KiB prefix-compressed blocks with restart points, a block index, a CRC32C per block and a versioned footer. |
| **Flush** | A full memtable becomes a table: written to a temporary file, synced, renamed, and only then is its log deleted. |
| **Reads** | `get` checks sources newest first. `scan` merges every source through a heap and hides deleted keys. |
| **Recovery** | `open` replays the log, drops a record cut short by a crash, and stops on a checksum mismatch. |

## Try it

You need `git` and `curl` on Linux x64. On macOS or ARM, install a JDK 25, set `JAVA_HOME`, and skip
the second line.

```bash
git clone https://github.com/rahul-j0shi/shale.git && cd shale
./scripts/bootstrap.sh && source scripts/env.sh   # a checksum-verified JDK 25, inside the repo
./gradlew :shale-core:jar
jshell --class-path shale-core/build/libs/shale-core-0.0.1-SNAPSHOT.jar scripts/try-shale.jsh
```

The script writes, reads, deletes, scans and reopens a database in a temporary directory, then leaves
you at a prompt with `db` open.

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

There is no default durability, so a caller always chooses. `NONE` returns once the write is in the
operating system's cache. `SYNC` returns after an fsync. The
[embedding guide](documentation/guides/embedding-shale.md) covers setup, threading, errors and
metrics.

## How it works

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

- **Order is the durability argument.** The log record is written before the memtable sees it, and
  a table is durable before its log is deleted. Each point where data becomes durable carries a
  `// DURABILITY:` comment, so `grep -rn "DURABILITY:" shale-core/src/main` lists them.
- **Readers never lock.** A read takes one volatile snapshot of the current memtables and tables.
- **Every version is kept.** A key is stored with a sequence number, newest first, so a read stops
  at the first version it meets.

The [architecture pages](documentation/architecture/README.md) explain each part with diagrams, and
the [decision records](documentation/adr/README.md) say why it is built this way and what was
rejected.

## How it is tested

161 tests run on every pull request and every push to `main`. Each row covers one kind of failure and says nothing about the others.

| Failure | Test |
|---|---|
| **A crash cuts the log short** | The log is truncated at every byte offset. Recovery must return exactly the complete records. |
| **Bytes change in a table** | Every byte of a small table is changed in turn. Each change must be detected or make no difference. |
| **Restarts** | Thousands of random operations run against a `TreeMap`, with restarts in between. |
| **Readers during writes** | Four writers and four readers run together, over several seeds. |
| **An accidental format change** | Checked-in log and table files must still decode to the same contents. |
| **Power loss, failed fsync, `kill -9`, damaged log bytes** | Not tested yet. This is the next piece of work. |

## Limits

- **Disk use only grows.** There is no compaction, so overwritten and deleted data stays on disk, and
  reads slow down as tables pile up.
- **`SYNC` survives a process crash, but not every power loss.** The files are synced, but
  their directory entries are not.
- **One process at a time.** Nothing stops a second process from opening the same directory, and
  doing so will corrupt it.
- **A flush blocks writers** until the table is on disk.
- **No atomic multi-key writes and no snapshots.** A cursor may see writes made after it opened.
- **No performance numbers are published,** because none have been measured.

The [full list](documentation/guides/embedding-shale.md#10-current-limitations--read-before-relying-on-it)
says which milestone lifts each one.

## What comes next

In order. None of this is built on `main` yet.

1. **Make recovery trustworthy:** checksummed log headers, a manifest, directory syncs, and tests that
   crash the engine at every file operation.
2. **Finish the engine:** group commit, background flush, compaction that can be set anywhere between
   leveled and tiered, bloom filters, atomic batches and snapshots.
3. **Measure it:** the same workloads on Shale and RocksDB, with the setup and raw results published.
4. **Study it:** write stalls, garbage-collector pauses and filter memory, each compared with
   published research.

The [plan](documentation/roadmap/completion-plan.md) has the detail, and the
[changelog](CHANGELOG.md) has what has shipped.

## Read the code

Start with these, in this order. Everything is under
[`shale-core/src/main/java/dev/shale`](shale-core/src/main/java/dev/shale).

| Read | To see |
|---|---|
| `internal/key/InternalKey.java` | how a key, a version and a deletion fit in one sortable byte string |
| `wal/WalWriter.java`, `wal/WalReader.java` | how a record is made durable, and how a torn one is recognised |
| `memtable/SkiplistMemtable.java` | how readers stay lock-free beside one writer |
| `sstable/BlockBuilder.java`, `sstable/Block.java` | prefix compression, and binary search over restart points |
| `iterator/MergingIterator.java`, `iterator/ReconcilingCursor.java` | many sorted sources read as one |
| `Shale.java` | how the parts are wired together |

The byte layouts are specified in [`wal/format.md`](shale-core/src/main/java/dev/shale/wal/format.md)
and [`sstable/format.md`](shale-core/src/main/java/dev/shale/sstable/format.md), each with a worked
example.

## Build it

```bash
./gradlew build       # format check, lint, compile, dependency check, fast tests
./gradlew crashTest   # crash-recovery tests
```

The build fails if `shale-core` gains a runtime dependency. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Sources

Shale follows LevelDB's log, skiplist and table designs, and *Database Internals* (Petrov, 2019).
Each core class links the source it follows and says where it differs.

## License

[Apache License 2.0](LICENSE)

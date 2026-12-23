# Testing

A storage engine's tests are not a quality gate bolted onto the side — they are the only
reason to believe any durability claim the code makes. The roadmap sets the thresholds
for advancing between milestones, and every one of them is a test result.

---

## 1. The five tiers

| Tier | Tag | Runtime | Runs | Built |
|---|---|---|---|---|
| Unit | (none) | < 10 s total | Every build | ✅ M0 |
| Model | `@Tag("model")` | ~1 min | Every build | ✅ M0 |
| Property | `@Tag("property")` | ~2 min | Every build | ✅ M0 (untagged; runs in the default task) |
| Crash | `@Tag("crash")` | ~10 min | Pre-merge, nightly | ⚠️ partial — WAL truncation only (M1); log-framing matrices at M4.5; fault injection at M5 |
| Soak | `@Tag("soak")` | hours | Nightly, before a milestone tag | ❌ M6 — needs compaction to be worth running |
| Logic (ShaleDB) | (none; `.slt` files) | < 1 min | Every build | ❌ D2 — sqllogictest-style SQL suites and the differential query test |

`./gradlew build` runs the first three; `crashTest` is a separate task. **This section is a
specification, not a status report** — the last column says what exists. Where a tier
describes machinery that is not built (the `FaultInjectionEnv` below, the soak workload),
the milestone that builds it is named. Do not read an unbuilt tier as a claim.

### Unit
Ordinary focused tests. Fast, no filesystem unless the class under test is about the
filesystem, no sleeping, no randomness without a logged seed.

### Model — the highest-value test in this project
Run a randomised operation sequence against the engine and against a reference
`TreeMap<byte[], byte[]>` with the same comparator. After every operation, and after
every restart, assert the two agree — on point lookups, on full iteration order, and on
range scans.

Build this in **M0, before the engine exists.** It costs an afternoon and it will catch
more real bugs than every other test you write, because it checks the thing you actually
care about (the engine behaves like a sorted map) rather than the thing you thought to
assert.

The model harness must exercise: put, delete, overwrite, range delete, restart, flush,
compaction, and snapshot reads — with the operation mix and key distribution
configurable, and with the seed printed on failure and pinned into a regression test.

### Property
jqwik, with shrinking. Properties worth stating:
- Encode/decode round-trip for every on-disk structure.
- Comparator is a total order: antisymmetric, transitive, consistent with equality.
- Compaction preserves the newest visible version of every key and drops nothing
  reachable by a live snapshot.
- Recovery from any prefix of the WAL yields a state consistent with some prefix of the
  acknowledged writes.
- A bloom filter never returns a false negative. Ever, for any input.

### Crash
*Partly built (M1): `ShaleCrashTest` truncates the WAL at every byte offset. The
`FaultInjectionEnv` below arrives at **M5** (its plan, §2.7), with the manifest it needs to test.*

All engine file I/O goes through an `Env` (LevelDB's name). Crash tests swap in
`FaultInjectionEnv` (after RocksDB's `FaultInjectionTestEnv`), which wraps real files and can,
deterministically:
- **crash at a chosen operation index** — every create, append, sync, rename, delete and
  directory sync is numbered;
- **simulate power loss** — truncate each file to its length at its last sync, or keep a seeded
  torn prefix of the unsynced tail, and undo every create, rename or delete not followed by a
  directory sync. Each file is truncated independently, which also covers writes reordered
  across files;
- **fail one operation** with a real `IOException` (an fsync error, `ENOSPC`).

Byte corruption is covered separately, by three fixture families per format:

| Family | Probes |
|---|---|
| Valid files and operation histories | semantics, and agreement with the documented format |
| Bit and byte mutations with checksums left alone | that every checksum and exceptional branch fires |
| Malformed structures with valid checksums | bounds, roles, arithmetic and structural invariants |

The acceptance rule is not "every changed file throws". It is: invalid structure is rejected
through `CorruptionException`, valid data decodes exactly, and no mutation silently changes the
logical answer within the protection the format claims.

**Name the failure model.** Every test, and every claim citing it, states which model it covers:
clean restart, damaged bytes, torn tail, process death, simulated power loss or physical power
loss (ADR-0024 §7). A pass in one never stands in for another.

The core assertion is always the same: **no acknowledged write is lost, and the engine
either opens correctly or reports `CorruptionException` — never both partly.**

Systematic coverage beats random: for a small database, crash at *every* operation index
and truncate at *every* byte offset. Both spaces are small enough to enumerate and both
find real bugs immediately.

### Logic (ShaleDB)
*Not built. Arrives at **D2**.* SQL behaviour is specified by `.slt` files in
`shale-db/src/test/resources/logic/`, in the style of SQLite's sqllogictest: `statement ok`,
`statement error <text>`, and `query` blocks with expected rows. Alongside them, a differential
test runs seeded random queries through the real planner and a naive reference executor and
requires identical results. From D5, the crash tier also holds a **process-level kill test**:
the server runs in a child JVM, is killed with SIGKILL mid-load, and every acknowledged commit
must survive the restart.

### Soak
*Not built. Arrives at **M6**: without compaction there is no backlog to soak, and the
engine would simply accumulate one SSTable per flush until the disk filled. The
`soakTest` Gradle task is registered and currently selects no tests.*

Hours of continuous mixed workload with periodic restarts, checked against the model,
with memory and file-descriptor counts asserted flat. This is what finds the reference-
counting leak and the compaction backlog that only appears after 40 minutes.

---

## 2. Determinism

Flaky tests are fatal to this project specifically: when a crash test fails once in
fifty runs, you cannot tell a real durability bug from test noise, and the natural
response — rerunning until green — trains you to ignore the exact signal you built the
suite to produce.

- **No `Thread.sleep`, anywhere.** ([Principle N8](principles.md).) Time comes from an injected
  `Clock`; tests use a manual clock they advance explicitly.
- **No wall-clock timeouts as assertions.** Never "this should finish within 5 seconds".
- **Every random source is seeded**, the seed is derived from a single test-run seed,
  and it is printed on every failure:
  ```
  FAILED: seed=8412339070165231107 — reproduce with -Dshale.test.seed=8412339070165231107
  ```
- **Every failure is reproducible from its seed alone.** If it is not, the test has an
  unmanaged source of nondeterminism — fix that before fixing the bug.
- **Background threads are controllable.** Flush and compaction executors are injectable;
  tests use a deterministic executor that runs tasks on demand, so a test can say
  "flush now, then compact once, then read" instead of waiting and hoping.

The same discipline is what lets the M5 crash tests run the engine over a simulated
filesystem (FoundationDB-style): if the engine is already clock-, random-, and
executor-injected, simulation is an extension rather than a rewrite.

---

## 3. Naming and structure

```java
@Test
void get_afterFlush_returnsValueFromSSTable() { }

@Test
void recover_withTornRecordAtTail_dropsOnlyTheTornRecord() { }

@Test
void compaction_withLiveSnapshot_retainsShadowedVersion() { }
```

`methodOrScenario_condition_expectedResult`. No `test` prefix, no `shouldXxx`, no prose
sentences in `@DisplayName` that duplicate the method name.

- Arrange / act / assert, separated by blank lines, in that order.
- **One behaviour per test.** Multiple assertions are fine when they describe one
  behaviour; two acts are not.
- AssertJ for assertions, with a message when the failure would otherwise be cryptic.
- No logic in tests — no loops that build expectations, no conditionals. A test with an
  `if` in it is a test that can pass without checking anything.
- Test fixtures build through named helpers that read as intent:
  `givenSSTableWith(keys(1, 100))`, not forty lines of inline setup.

---

## 4. Rules that are not negotiable

- **Every bug fix begins with a failing test**, committed together with the fix, and the
  commit body states that the test fails without it.
- **Never disable, skip, or weaken a test to get a green build.** ([Principle N7](principles.md).)
  A quarantined test is a deleted test with extra steps.
- **Never regenerate a golden file to make a test pass.**
  (`on-disk-formats.md` §4.)
- **Every durability claim in Javadoc has a corresponding crash test**, and the Javadoc
  names it. An untested claim gets deleted from the Javadoc.
- **No test touches a shared directory.** Each test gets its own temp directory, and
  asserts it is empty of unexpected files at teardown — leftover files are how you find
  a lifecycle bug.
- Coverage is not a target and is not gated on. A high coverage number on a storage
  engine with no crash tests means nothing. Measure it, look at what is uncovered, do
  not optimise the number.

---

## 5. Benchmarks are not tests

Benchmarks live in `shale-bench`, run through JMH, and never run in the normal build.

- Every JMH benchmark declares `@Fork`, `@Warmup`, and `@Measurement` explicitly, and
  consumes results via `Blackhole` — a naive timing loop on the JVM will report numbers
  that are wrong by an order of magnitude because of dead-code elimination and
  constant folding.
- Macro workloads mirror recognisable names so results are comparable to published
  numbers: `fillseq`, `fillrandom`, `readrandom`, `readwhilewriting`, `seekrandom`.
  Reference baselines (RocksDB, SQLite) run the same workloads (ADR-0013).
- Every benchmark run records: commit SHA, JDK version, hardware, and full engine
  configuration. A number without its configuration is not a result.
- Benchmark results referenced in a `perf` commit are committed under
  `documentation/benchmarks/NNNN-description.md`, so the trailer's claim can be checked
  later. (See `commits.md` §4.)

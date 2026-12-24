# Phase 0: show the cracks, then close them

> Each step says what to do and why in plain words, then gives the details for whoever builds it.
> [What is next](../next.md) · [Words and codes](README.md)

**In short:** first we make the project's pages honest. Then we build a web page that attacks Shale and shows its weak spots as glowing cracks. Then we close the cracks. About 14 days of work are left.

**Finished when:** anyone can try the attack on their own phone, and a new log shows no crack.

Follow this page from top to bottom. You will meet steps 1.7 to 1.9 here, before 1.1. We moved them forward and kept their old numbers, because other pages use those numbers.

## 0.4 Tell one story · 1 day left

The project's front page on GitHub now describes what really exists. Several other pages still say that the goal is a complete database, which is a much bigger product with an engine like Shale inside it. That is no longer the plan. This step makes every page tell the same story.

The README and license are on `main`. The other pages still describe a SQL database as the goal.
- **Build:**
  - ADR-0025, engine first. One page that amends ADR-0013. The other pages to change are in the [cleanup list](cleanup-list.md).
  - `charter.md` and `completion-plan.md`, rewritten around the engine and the six phases.
  - `roadmap/later/`, holding the seven SQL plans (D1 to D7), moved unchanged.
  - The GitHub description, topics and settings. Only the owner can change those.
- **Rule:** what is done and what is next lives in `next.md`. Every other page links there.
- **Trap:** moving the SQL plans breaks links. Search all Markdown for `roadmap/d` first. `scripts/check-links.py` finds any that you miss.
- **Done when:** outside `later/`, the ADRs and the changelog, no page calls the SQL layer the goal.
- **Branch:** `docs/engine-first`

## 0.5 Repair the speed test · 0.75 day

The project has a test that should measure Shale's speed. It fails today, because nobody has told it yet what to time. A few warnings also appear each time the code is turned into a working program. This step fixes both.

The benchmark task fails today because no benchmark exists, and the build prints warnings. Fix both, one commit per row.

| File | Change |
| --- | --- |
| `shale-bench/src/jmh/java/dev/shale/bench/micro/VarintsBenchmark.java` | A first small benchmark: encode and decode numbers of 1, 5 and 10 bytes |
| `shale-bench/build.gradle.kts` | Read `-PjmhIncludes` and `-PjmhQuick`. Quick means one fork and one short round |
| `shale-core/build.gradle.kts` | Replace `by tasks.registering`, which Gradle 10 removes. Cut the long comment to two lines |
| `build.gradle.kts` | Take JUnit's version from the version catalog. Move the `Thread.sleep` note that sits above `crashTest` |
| `config/checkstyle/checkstyle.xml` | Correct the messages that name SLF4J, `java.time.Clock` and RPC, and the byte-order one that calls itself a warning |
| `.editorconfig`, `.gitignore` | Drop the proto and Makefile sections |
| `.github/workflows/build.yml` | Run the quick benchmark, build on `v*` tags, and cut the opening comment from 13 lines to 3 |

- **Test:** `./gradlew help --warning-mode all` prints no warning, `./gradlew build crashTest :shale-bench:jmh` passes, and the quick benchmark takes under a minute.
- **If you use a Mac:** also do M4.5 Step 0 now, which makes `bootstrap.sh` work on macOS and ARM.
- **Branch:** `build/repairs`

## 0.6 Correct what is wrong · 0.5 day

Two pages claim things that are not true, and one list is kept in two places. This step corrects all three.

- `shale-bench/README.md` says the benchmark task runs with nothing to do. It fails.
- `sstable/format.md`, line 140, claims more damage testing than exists.
- The completion plan and the bug log both list the defects. Keep the bug log's list.
- **Branch:** `docs/true-claims`

## 0.7 Show the cracks · 5 days

This is the main idea of the whole project. A web page saves eight notes in Shale and then attacks them.

A saved file is a long row of tiny on-off switches, called bits. The page flips one bit, asks Shale for the notes back, and puts the bit right again. Then it does the same with the next bit, until it has tried them all.

In the picture, each bit is one small square in a block of rock. Sometimes notes vanish and Shale says nothing. Then the square glows red, like a crack.

The attack is real. Shale's own code runs inside the page, on the visitor's phone. A quick first version of the page exists. This step builds it properly. From then on, the picture is drawn again each time the code changes, so it always shows the truth.

- **Ask the owner first** about three things: a new module, a new tool for the build, and a public address for the page.
- **Start from:** the prototype. It is not in the repo, so ask the owner for it. `Lab.java` runs the attack, `Map2.java` runs the same attack on normal Java, and `page/` is the web page.
- **Build:**
  - A module `shale-cracks`, never part of a release. TeaVM 0.17.1 turns `shale-core`, unchanged, into JavaScript. TeaVM is needed only to build. `shale-core` still has no dependency. ADR-0030 first.
  - `CrackMap`, one class that runs the attack both in Java and in the browser. Each flip gets its own copy of the whole folder and one of four results: harmless, caught, lost, or crashed with the wrong error.
  - Small stand-ins for the Java classes that TeaVM lacks: `FileChannel`, `Files`, `CRC32C`, `AtomicReferenceArray` and `HexFormat`. After 1.12, an `Env` that lives in memory replaces the ones for files.
  - The page: attack the eight notes or your own, tap a red square to see what vanished, cut the power halfway. Plain HTML and JavaScript, with no framework.
  - A Gradle task `crackPicture`, which writes the picture and a CSV with the counts.
- **Rules:**
  - "Lost" means that `get` or `scan` gives anything but the exact notes, and no error was thrown.
  - The page says what it tests: one bit at a time, in one small log.
  - Results for other databases stay off the page until 3.3 repeats them with a script that anyone can run.
- **Tests:**
  - With 12 notes, each saved with `SYNC`, today's code gives 3,992 flips and 101 losses. Get the same.
  - Run the JavaScript in CI too. It must give the same result as Java for every single bit.
  - CI draws the picture again and fails if the saved one is out of date.
- **README then:** the picture and a link to the page at the top, and "What comes next" in the new order.
- **Done when:** the page works on a real phone. The prototype was never tried on one.
- **Branch:** `build/crack-page`

## Close the cracks · 6 days

The crack has one cause. In front of each entry in the log, Shale writes a small label that says how long the entry is. Shale trusts that label without checking it. The next three steps add the check. They fix four of the 12 known faults.

An earlier attempt already found most of the answers. We write the code again, cleanly, and use the earlier attempt to check our work.

This holds for every fix in 1.7 to 1.17. Write the code fresh. PR #5 already solved most of it, so use it as a reference, and use its saved log files as the exact target. Four of its shortcuts stay behind:
- methods that quietly use the real disk;
- `acquire()` where the glossary says `retain`;
- `Recovery` helpers that other classes call;
- ordering files by their largest sequence number.

Steps 1.7 to 1.10 come before the big file is split in 1.4. That is safe: 1.7 to 1.9 change only comments in `Shale.java`, and 1.10 changes only how it opens a log. Write comments in the new style from the start, because the cleanup in 1.6 comes later.

### 1.7 Keep three old logs for testing · 1 day

The next steps change how Shale writes its log. But a log that was written before the change must still open afterwards. So we first save three small logs made by today's Shale. From then on, every new version has to prove that it can still read them.

- **Start from:** M4.5 Steps 1 and 2.
- **Build:** `golden/wal/v1/two-puts.wal`, `fragmented.wal` and `block-padding.wal`, each with a `.json` that lists its contents and where each record ends. Never run the generator again.
- **Also:** remove the Javadoc promises that are not true yet, about snapshots and power loss.
- **Trap:** PR #5 has files with the same names. If yours differ, find out why before going on.
- **Branch:** `m04-5/v1-fixtures`

### 1.8 Check a length before using it · 2 days

Each entry in the log starts with its own length, such as "the next 20 letters belong together". If the disk damages that number, it could say two billion. Today, Shale may believe it, and then read the wrong data or lose its place. After this step, Shale checks that a length makes sense before it uses it. If it doesn't, Shale reports damage.

- **Start from:** M4.5 Step 3, with its table of test cases. Closes SH-11, SH-13 and part of SH-08.
- **Files:** `Varints`, `WalRecordCodec`, `WalReader`.
- **Rules:**
  - Compare a length with the bytes left while it is still a `long`. Only then narrow it or allocate.
  - Bad input throws `CorruptionException` with the field, offset, expected and actual values.
  - Never wrap a decoder in `catch (RuntimeException)`. It would hide the next bug.

### 1.9 Protect the label on every log entry · 3 days

Every log entry has a small label that says how long it is and what kind it is. Nothing protects that label today. If it gets damaged, Shale can think that the log ends there. Then it drops everything after that point, and says nothing.

This step adds a checksum to the label. That is a number worked out from the label and kept beside it. When Shale reads the label, it works the number out again. If the two are different, the label has been damaged.

The crack page shows whether it worked. In a new log, no square may glow red any more.

- **Start from:** M4.5 Step 4 and ADR-0024. Closes SH-18 and SH-08 for new logs. 1.10 closes them for old ones.
- **Format:** WAL v2. The header grows from 7 to 11 bytes: payload checksum (4), length (2), type (1), header checksum (4). v1 stays readable.
- **Files:** a new `internal/log` with `LogFormat`, `LogWriter`, `LogReader`, `LogReadResult` and `format.md`. `WalWriter` and `WalReader` call it. The manifest will use it too.
- **Rule:** a file's version and its framing version are separate, since WAL v3 will keep v2 framing. `LogReader` takes the framing version.
- **Order:** write `format.md`, move v1 across with its saved files unchanged, then add v2.
- **Tests:** a record at every position in a block, every header bit flipped, every other byte changed, and a cut at every offset.
- **Done when:** the output matches PR #5's v2 files byte for byte. Separate code wrote those, so a match is real proof. The crack page counts 0 losses, as PR #5's code did in the prototype (4,376 flips).
- **Commit trailers:** `Format-Change: wal v2: 4-byte header CRC per fragment` and `Reversible: no: on-disk framing`

## 0.8 Tell people · 1 day

One short article tells the story: how a picture made the fault visible, and how it was closed. You choose where it gets posted.

- **Build:** about 800 words, with the picture before and after, both counts, the cause, and a link to the test.
- **Say the limits too:** one bit at a time, in one small file. If one bit is bad, Shale now refuses to open until someone repairs the log (1.10).
- **Do not claim** that Shale is better than another database.
- **Only the owner posts it.**

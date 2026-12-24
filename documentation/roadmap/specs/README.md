# Build specs: words and codes

This is the step-by-step plan for building Shale. You do not need to be a programmer to follow it. Every step starts with a few plain sentences that say what it does and why. The details for the builder come after them.

Read this page first. It explains how Shale works, using one phone number.

## What Shale is

Shale is a piece of software that remembers things for other programs. A contacts app could hand it a name and a phone number, and ask for the number again later. The name is called the **key**, and the number is called the **value**. Software like this is called a storage engine, or just an engine.

Saving is the easy part. The hard part is never losing anything, even if the power goes out halfway.

That is also the main idea of this project. We attack Shale's saved file on purpose, in public, on a web page. Every weak spot shows up as a glowing crack. Then we close the cracks. Phase 0 builds that page.

## The story of one phone number

Picture a clerk who keeps phone numbers on paper. Shale works the same way. Steps 1 to 6 work today, and steps 7 and 8 still have to be built.

1. **You save Asha's number.** The clerk writes it on the next empty line of a notebook. Now it is safe. The notebook is called the **log**.
2. **The clerk also puts it on a board on the wall.** The board is in alphabetical order, so names are quick to find. It stands for the computer's memory, which is fast but goes blank when the power fails. The notebook stands for the disk, which is slower but keeps things without power. The board is called the **memtable**.
3. **The board fills up.** The clerk copies everything onto a sheet, in order, and puts the sheet in a cabinet. Now the board can be wiped clean. The old notebook pages can be thrown away too, because the sheet holds the same numbers. A sheet is a file on the disk. It is called a **table**, and this copying is called a **flush**. A sheet is never changed again.
4. **Asha gets a new number.** The clerk leaves the old sheet alone and writes the new number in the notebook and on the board. Asha now appears twice, and the newer entry counts.
5. **You ask for Asha's number.** The clerk looks at the board, then at the newest sheet, then at older ones, and stops at the first Asha.
6. **You delete Asha.** Old sheets cannot be changed, so the clerk writes a new entry: "Asha: deleted". This kind of entry is called a **tombstone**.
7. **Sheets pile up.** From time to time, the clerk copies several sheets onto one new sheet and throws the old ones away. Only the newest entry for each name is copied, and numbers that nobody needs any more are left out. This is called **compaction**. New sheets go in the top drawer of the cabinet, and merged ones move down a drawer. The drawers are called **levels**.
8. **A list on the cabinet says which sheets count.** Anything not on it is ignored. The list is called the **manifest**.

What if the power fails? The board goes blank, but the notebook is still there. The clerk reads it and fills the board again. This is called **recovery**.

Two rules keep everything safe, and most of the steps protect one of them:

1. Write it in the notebook **before** you say "saved".
2. Put the new sheet in the cabinet **before** you throw away the old pages.

## Five more words

| Word | What it means |
| --- | --- |
| Sync | Waiting until the data is really on the disk. Computers often put off writing for a few seconds, and a power cut in those seconds would lose the data |
| Checksum | A number worked out from the data and kept beside it. Later, Shale works it out again. If the result is different, the data has been damaged |
| Snapshot | A look at the data as it was at one moment |
| Bloom filter | A small hint that says "this name is definitely not on this sheet", so Shale can skip it |
| Stall | A pause in saving, because the work in the background has fallen behind |

## For the builder

Work from top to bottom. A step gives its design, its rules, its tests and when it is done. Five steps fix a mistake in the repo's own plans that would be costly to find later: 1.11, 1.15, 1.20, 2.6 and 2.13.

**For every step:**
- `./gradlew build crashTest` passes at every commit.
- Golden files stay as they are, unless the step changes a format.
- Every fix comes with a test that fails without it.
- The [standards](../../conventions/) cover style, commits and the rest.

**Codes you will meet:**

| Code | What it is |
| --- | --- |
| 1.17 | A step in these pages |
| M5, M5 Step 5, M5 §2.4 | A milestone in the repo's older plans, in `documentation/roadmap/`. "Start from M5 Step 5" means: read that first. The step here lists only what differs, and it wins. Then correct the repo's page |
| SH-08 | A defect in the repo's bug log |
| PR #5 | An earlier, unmerged attempt at the fixes in 1.7 to 1.17. Use it as a reference |
| ADR-0015 | A one-page decision record. "First" means: write it before the code. Numbers 0018 to 0023 are kept for the SQL layer and online backup |
| v0.5.0 | A release |

**Milestones:** 1.7 to 1.11 are M4.5 (integrity). The rest of Phase 1 is M5 (manifest). Phase 2 is M5.5 (write path), M6 (compaction) and M7 (filters, batches, snapshots). Phase 3 is M8, Phase 4 is M9 and Phase 5 is M10.

**More words:**

| Word | Meaning |
| --- | --- |
| fsync | The system call behind a sync |
| acknowledged | The engine has told the caller that the write is saved |
| WAL, segment | The write-ahead log, and one file of it |
| framing, fragment | How log records are cut into checksummed pieces |
| torn tail | A last record cut short by a crash. Safe to drop |
| corruption | Damage anywhere else. The engine stops and says where |
| `CURRENT` | The small file that names the live manifest |
| prefix check | After a crash, the data must equal the history up to some write, with no holes |
| immutable memtable | A full memtable that is waiting to be flushed |
| skiplist | The sorted list inside the memtable |
| SSTable | A table file: blocks of keys, an index, and a footer that finds the index |
| internal key | The key, plus a sequence number and a type (put or delete) |
| sequence number | A counter that grows with every write. Higher is newer |
| read view | The memtables and files that one read uses |
| run | Files in one level that do not overlap and act as one sorted list |
| leveled, tiered | Leveled keeps one run per level, so reads are cheap and writes costly. Tiered lets runs pile up first, which is the reverse |
| W | One number per level that moves it between leveled and tiered |
| amplification | Extra work or space per byte written, read or stored |
| p99.9 | The delay that only 1 request in 1,000 exceeds |
| `Env` | The object that does all file work. Tests swap in one that can fail |
| golden file | A saved example file that every version must still read |
| invariant | A rule that must hold at every moment |

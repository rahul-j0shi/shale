# The story of Shale

## A box that remembers

Picture a box. You tell it something, and tomorrow you ask for it back. The computer has been off all
night, and the box still knows.

Many apps have a box like that inside. It is called a storage engine, and hardly anyone ever sees it.

So how does it work? You can read about it, or you can build one and look inside. I built one, and called it
Shale. I made a rule: no ready-made storage parts. A ready-made part is a wall that you can't see through.

## July: a very big plan

I wrote the first page on 20 July 2026, before there was any program. It was a plan, and not a small one.

First, build the box. Then build lots of boxes, on lots of computers, and let them vote on what is true. If
one computer breaks, the others carry on. That part had a name too: Flotilla, a fleet of little ships.

One of the first things built was a toy. It is a plain sorted list that does the same job as the box, and
it is so simple that there is hardly anything to get wrong. Ever since, the tests ask the box and the toy
the same questions, thousands of them, and the answers have to match.

Then it went fast. Think of the box as a careful clerk in a little office. First the clerk got a notebook, to
write every note down in. Then a board on the wall, to find notes quickly. Then sheets of paper, to keep them
for good. Then a way to look through all the sheets at once. By 8 August, the box worked.

And on 29 July, along with the notebook, a bug moved in. Nobody saw it. Keep that date in mind.

## September: the test that liked everything

There was one test that mattered most. It cut off the end of the notebook, as a crash would, at one spot after
another. Then it read the names on the notes that came back. Each one had to be real, and in the right order.
The test passed every time.

Then came an odd question. What if Shale brought back nothing at all? Would the test notice?

It wouldn't. An empty box has no wrong names in it. For almost six weeks, a Shale that forgot everything after a
crash would have passed that test.

So the test got nosier. Now it also asks whether anything is missing, and whether each note still says the
same thing. To make sure, I broke Shale on purpose. The old test was still happy. The new one was not.

That became a rule. Don't trust a test until you have seen it fail.

## September again: the plan changes its mind

The fleet of ships had a problem. It was a grand thing to build, but what was it for?

There was a better question. When you save one little thing in a database, how much work goes on underneath
that you never see? So I cancelled the ships. The new plan was a whole database with see-through walls.

Every part of it got a plan of its own, down to the last detail. That was useful at least once. One of those
plans had a mistake in it: you could ask for today's note and get yesterday's. It was still only a plan, so
fixing it took an eraser and no code.

But the pages kept coming.

## October: one tiny switch

A file is a long row of tiny switches, called bits. Each one is on or off.

Shale's own pages said that a test had damaged every spot of the notebook. In October, an outside review came
to look, and tried it for real. It flipped a switch, started Shale, and asked for the notes. Then it
tried another one.

Both times, the notes were gone. Shale did not complain. It started up as usual, with nothing in it, and threw the notebook
away.

How can one switch do that? In front of every note, Shale writes a small label. The label says how long the
note is: 16 letters, say. Flip the wrong switch, and it says 16,400.

Shale reads that and looks at the file. The file ends long before that. And Shale knows what it means when a
file ends too early: the power went out in the middle of a note. Shale never
promised anyone that a half-written note was safe. So it drops the note, and stops reading there.

After a real power cut, that is just right. This time there was no power cut. There was a label with a wrong
number on it, and Shale believed it. (The label also says what kind of note comes next. Flip a switch there,
and Shale can mistake the note for empty space, and skip it.)

**Where did the bug come from?** Remember 29 July, the day the notebook was built? It had been there since
then. I had borrowed the layout of the notebook from LevelDB, a well-known engine. The page about that choice
did wonder what a wrong length could do. It checked one danger, that Shale might run out of memory, and
stopped wondering.

**And that test?** Nobody had written it. The page said that it existed, and nobody had checked.

Shale believed a label, and people believed a page. It was the same mistake twice.

## December: a pile of papers

Shale is not the first box of its kind. What have other people found in theirs?

Time for some reading: six new research papers, and more than twenty other papers, articles and manuals. The
whole pile is [at the end](#the-reading-pile). A few things stuck.

**Break it on purpose.** Some researchers [looked at eleven programs](https://cs.uwaterloo.ca/~alkiswan/papers/alice-osdi14.pdf)
and asked what a crash could do to their files. They found 60 weak spots. So Shale's tests will play a
trick like that. Shale waits until each note is really on the disk. The tests will skip those waits, one by
one, and see if anything notices.

**Don't just try again.** When saving to a disk fails, trying once more sounds sensible. It
[can lose data](https://www.usenix.org/conference/atc20/presentation/rebello). So Shale will stop.

**Keep the toy.** Amazon tests [part of its storage](https://jamesbornholt.com/papers/shardstore-sosp21.pdf)
against simple toys too, and crashes them as well. Shale's toy will learn about crashes.

**Guess the traffic jams.** A box like this sometimes has to stop and tidy up while new notes wait.
[Some maths](https://arxiv.org/abs/2609.14370) can guess how often. Is the guess right for Shale? That gets
tried later.

**No, thank you.** Some programs [learn to guess](https://arxiv.org/abs/2508.00882) where a note is. That is faster.
But one kind sometimes says "not here" about a note that is there. Not in this box.

Most of the clever ideas stayed on the shelf. A small box does not need them all.

And then there was Shale's own pile. By now there were about 89,000 words about Shale, and the program itself
had about 2,000 lines. Almost half of those words described things that did not exist. And the box at
the bottom of it all could still forget everything.

So the plan changed its mind once more. The big database can wait. First, make the box good.

## December again: what if you poke it everywhere?

The review had found two bad switches. How many are there?

There is a simple way to find out. Save 12 notes. Flip the first switch, start Shale, and look. Put it back.
Flip the next one. Keep going until you run out of switches.

There are 3,992. Shale noticed 3,891 of them and refused to start, which is what it should do. The other 101
times, notes vanished and Shale said nothing.

Now draw every switch as a little square of rock, and let the bad ones glow. You get a crack. Shale happens
to be a kind of rock that splits.

That picture is now the first thing on the list. It will be a page where anyone can do the poking.

## Today

The crack is still open. The repair is decided: every label gets a check of its own, a number worked out from
the label and written beside it. If the two don't fit together, Shale stops and says where. It never again
believes a label that it has not checked.

A trial version of the repair was poked too. Its labels are longer, so its file has more switches: 4,376. It
lost nothing. Now it has to be built properly.

When the 101 is a 0, this page gets its next chapter.

## Poke it yourself

If you know how to type commands into a terminal, you can do this today. It needs
[a few tools](../README.md#try-it) and takes a few seconds. It works in a temporary folder.

```bash
./gradlew :shale-core:jar
jshell --class-path shale-core/build/libs/shale-core-0.0.1-SNAPSHOT.jar scripts/show-the-crack.jsh
```

```
Bits flipped, one at a time:        3992
Shale noticed and refused to open:  3891
Harmless, every note came back:     0
Notes gone, and no warning:         101
The first loss: byte 21, bit 1: 0 of 12 notes left
```

---

## Where every part comes from

This part is for programmers, and for AI tools that get asked about the story. Each fact has a source, so
that you can check it. The review's own report is not in this repository, but its findings are, most of them
with a way to repeat them. The ids of older commits changed once, in December 2026 (`bc9fc4c`). Their dates did not.

**The bug**

| Question | Answer | Source |
|---|---|---|
| What is it called? | SH-18 is the wrong length. SH-08 is its twin: a wrong type, which makes Shale skip the entry as empty space | [bug log](bug-log.md#open-defects) |
| Is it fixed? | No. Steps 1.7 to 1.10 do that | [what is next](roadmap/next.md) |
| When did it get in? | 29 July 2026, with the first log writer and reader | commit `4e25869` |
| Where is it? | `WalReader.parse` uses the length and the type before it compares the checksum, and the checksum leaves out the length | [`WalReader.java`](../shale-core/src/main/java/dev/shale/wal/WalReader.java), [`wal/format.md`](../shale-core/src/main/java/dev/shale/wal/format.md) §5a |
| What was the reasoning then? | A corrupt length "can never drive an over-large allocation". That is true, and not enough | [ADR-0007](adr/0007-wal-block-log-format.md) |
| Who found it? | An outside engineering review of commit `acde019`, on 8 and 9 October 2026. Shale's own tests did not | [completion plan §11](roadmap/completion-plan.md#11-the-october-2026-engineering-review-where-each-finding-is-closed) |
| What is the smallest example? | Two `SYNC` puts. SH-18: byte 21 XOR `0x40`. SH-08: byte 22, bit 0 | [bug log](bug-log.md#open-defects) |
| Which test was claimed and missing? | A bit flip at every offset of the log. `WalTest` damaged two bytes, one in a note and one at the start of the file, and Shale caught both | The claim: `git show acde019:shale-core/src/main/java/dev/shale/wal/format.md`, at the end of §5. The [page today](../shale-core/src/main/java/dev/shale/wal/format.md) says that it was wrong |
| Where do 3,992, 3,891 and 101 come from? | [`show-the-crack.jsh`](../scripts/show-the-crack.jsh). Of the 101, 7 lose all 12 notes, and the others lose from 1 to 11 | run it |
| What is the repair? | A checksum over the label, option D of five | [ADR-0024](adr/0024-recovery-integrity-boundaries.md) |
| What do the counts leave out? | They flip one bit at a time, in one small log. They say nothing about bigger damage | the script |

**The rest of the story**

| When, in 2026 | What | Source |
|---|---|---|
| 20 July | The first plan: an engine, then a cluster called Flotilla | commit `3e49ef3` |
| 22 July | The toy, a `TreeMap` that tests compare against | commit `c89413a` |
| 29 July to 8 August | Log, memtable, tables, merged reads | [changelog](../CHANGELOG.md) |
| 7 September | The crash test learns to ask what is missing. It had not since 29 July (`b3d37f7`) | commit `4191b0b` |
| 26 September | The cluster is dropped, and a see-through database takes its place | [ADR-0013](adr/0013-shaledb-see-through-database.md) |
| 27 September | A compaction plan that could return old data is corrected on paper | commit `4eda591` |
| 11 October | A trial repair. It was never merged, and will be built again in smaller steps. In December it went through 4,376 flips without a loss | pull request 5, commit `7a606f7`, and the [specs](roadmap/specs/phase-0.md#19-protect-the-label-on-every-log-entry--3-days) |
| December | Ideas from the reading become steps in the build plan | [phase 1](roadmap/specs/phase-1.md), [phases 3 to 5](roadmap/specs/phase-3-to-5.md) |
| December | The engine has about 2,000 lines and its pages 89,000 words | [ADR-0025](adr/0025-engine-first.md) |
| 24 December | The engine comes first, and the crack comes before everything else | [ADR-0025](adr/0025-engine-first.md) |

## The reading pile

*Summary only* means that no more than a short version was read. What each one changed is in the
[build steps](roadmap/next.md).

**The six new papers:** [DiaLSM](https://arxiv.org/abs/2609.14370) ·
[a law for sizing Bloom filters](https://arxiv.org/abs/2606.18138) · [Scavenger+](https://arxiv.org/abs/2508.13935) ·
[O3-LSM](https://arxiv.org/abs/2603.05439) · [RESYSTANCE](https://arxiv.org/abs/2603.05162) ·
[LSM-OPD](https://arxiv.org/abs/2508.11862)

**On not losing data:** [ALICE](https://cs.uwaterloo.ca/~alkiswan/papers/alice-osdi14.pdf) ·
[ShardStore](https://jamesbornholt.com/papers/shardstore-sosp21.pdf) ·
[failed syncs](https://www.usenix.org/conference/atc20/presentation/rebello) (summary only) ·
[crash or damage?](https://pages.cs.wisc.edu/~aws/papers/fast18.pdf) ·
[one damaged spot](https://blog.acolyer.org/2017/03/08/redundancy-does-not-imply-fault-tolerance-analysis-of-distributed-storage-reactions-to-single-errors-and-corruptions/) (summary only) ·
[RocksDB's lost-write check](https://rocksdb.org/blog/2022/10/05/lost-buffered-write-recovery.html) ·
[Pebble's metamorphic tests](https://www.cockroachlabs.com/blog/metamorphic-testing-the-database/) ·
[FoundationDB's tests](https://apple.github.io/foundationdb/testing.html) ·
[TigerBeetle on safety](https://docs.tigerbeetle.com/concepts/safety/)

**On pauses and tidying:** [Luo and Carey](https://arxiv.org/pdf/1906.09667) ·
[SILK](https://files.usenix.org/s3fs-public/cdn/atc19-balmau.pdf) ·
[ADOC](https://www.usenix.org/conference/fast23/presentation/yu) (summary only) ·
[S-RocksDB](https://www.vldb.org/pvldb/vol19/p3202-shin.pdf) ·
[the compaction design space](https://arxiv.org/pdf/2202.04522) ·
[Cassandra's unified compaction](https://cassandra.apache.org/doc/latest/cassandra/managing/operating/compaction/ucs.html) ·
[Lethe](https://arxiv.org/pdf/2006.04777v2) · [Dostoevsky](https://scholar.harvard.edu/files/stratos/files/dostoevskykv.pdf) ·
[Vertiorizon](https://arxiv.org/pdf/2504.17178) · [ArceKV](https://arxiv.org/pdf/2508.03565)

**On finding things, memory and the rest:** [Monkey](https://cs-people.bu.edu/mathan/publications/sigmod17-dayan.pdf) ·
[learned filters](https://arxiv.org/abs/2508.00882) (summary only) ·
[Cassandra's trie memtable](https://www.vldb.org/pvldb/vol15/p3359-lambov.pdf) ·
[the mini-lsm course](https://skyzh.github.io/mini-lsm/00-overview.html) ·
[a survey of LSM engines](https://arxiv.org/abs/2507.09642) ·
[spatiotemporal composability](https://arxiv.org/pdf/2608.25512)

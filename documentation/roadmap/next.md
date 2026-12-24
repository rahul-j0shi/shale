# What is next

Work from the top down. Do the step marked **next**. A step with nothing beside it has not been
started. Each step is one piece of work on one branch. The number is only a step's name, so 1.7 can come
before 1.1.

The link opens the step's spec, which says what to build and how to know that it is finished. The older
plans in this folder, M4.5 to M8, give more detail. A spec says when you need one of them. **If a plan
and a spec disagree, the spec is right.** The plans for SQL, D1 to D7, are for after version 1.0.0.

When you finish a step, mark it **done** here, in the same branch. Then put **next** on the first step
that is not done.

## Phase 0: show the cracks, then close them

| Step | What | State |
|---|---|---|
| 0.4 | [Tell one story](specs/phase-0.md#04-tell-one-story--1-day-left) | **next** |
| 0.5 | [Repair the speed test](specs/phase-0.md#05-repair-the-speed-test--075-day) | **done** |
| 0.6 | [Correct what is wrong](specs/phase-0.md#06-correct-what-is-wrong--05-day) | **done** |
| 0.7 | [Show the cracks](specs/phase-0.md#07-show-the-cracks--5-days) |  |
| 1.7 | [Keep three old logs for testing](specs/phase-0.md#17-keep-three-old-logs-for-testing--1-day) |  |
| 1.8 | [Check a length before using it](specs/phase-0.md#18-check-a-length-before-using-it--2-days) |  |
| 1.9 | [Protect the label on every log entry](specs/phase-0.md#19-protect-the-label-on-every-log-entry--3-days) |  |
| 0.8 | [Tell people](specs/phase-0.md#08-tell-people--1-day) |  |

## Phase 1: never lose data

| Step | What | State |
|---|---|---|
| 1.10 | [When a crash looks like damage](specs/phase-1.md#110-when-a-crash-looks-like-damage--25-days) |  |
| 1.1 | [One name for each thing](specs/phase-1.md#11-one-name-for-each-thing--05-day) |  |
| 1.2 | [Close what you opened](specs/phase-1.md#12-close-what-you-opened--05-day) |  |
| 1.3 | [Test first, move later](specs/phase-1.md#13-test-first-move-later--1-day) |  |
| 1.4 | [Split one big file by job](specs/phase-1.md#14-split-one-big-file-by-job--25-days) |  |
| 1.5 | [Hide the inside](specs/phase-1.md#15-hide-the-inside--1-day) |  |
| 1.6 | [Clean up the notes in the code](specs/phase-1.md#16-clean-up-the-notes-in-the-code--1-day) |  |
| 1.11 | [Check that a file fits together](specs/phase-1.md#111-check-that-a-file-fits-together--2-days) |  |
| 1.12 | [One door to the disk](specs/phase-1.md#112-one-door-to-the-disk--2-days) |  |
| 1.13 | [A pretend disk that fails on command](specs/phase-1.md#113-a-pretend-disk-that-fails-on-command--2-days) |  |
| 1.14 | [Start and stop cleanly](specs/phase-1.md#114-start-and-stop-cleanly--2-days) |  |
| 1.15 | [Write down which files count](specs/phase-1.md#115-write-down-which-files-count--2-days) |  |
| 1.16 | [Know when a file can be deleted](specs/phase-1.md#116-know-when-a-file-can-be-deleted--3-days) |  |
| 1.17 | [Start from the list, and stop when saving fails](specs/phase-1.md#117-start-from-the-list-and-stop-when-saving-fails--4-days) |  |
| 1.18 | [Crash everywhere](specs/phase-1.md#118-crash-everywhere--3-days) |  |
| 1.19 | [Same work, different settings](specs/phase-1.md#119-same-work-different-settings--2-days) |  |
| 1.20 | [When the disk fails, and when we make a mistake](specs/phase-1.md#120-when-the-disk-fails-and-when-we-make-a-mistake--2-days) |  |
| 1.21 | [Really kill it](specs/phase-1.md#121-really-kill-it--2-days) |  |
| 1.22 | [Close Phase 1](specs/phase-1.md#122-close-phase-1--2-days) |  |

## Phase 2: finish the engine

| Step | What | State |
|---|---|---|
| 2.1 | [Measure first](specs/phase-2.md#21-measure-first--25-days) |  |
| 2.2 | [One wait for many saves](specs/phase-2.md#22-one-wait-for-many-saves--5-days) |  |
| 2.3 | [Write files in the background](specs/phase-2.md#23-write-files-in-the-background--4-days) |  |
| 2.4 | [Test it with many at once](specs/phase-2.md#24-test-it-with-many-at-once--4-days) |  |
| 2.5 | [Keep files in layers](specs/phase-2.md#25-keep-files-in-layers--4-days) |  |
| 2.6 | [Merge files safely](specs/phase-2.md#26-merge-files-safely--4-days) |  |
| 2.7 | [Choose what to merge](specs/phase-2.md#27-choose-what-to-merge--3-days) |  |
| 2.8 | [Merge without holding up saving](specs/phase-2.md#28-merge-without-holding-up-saving--4-days) |  |
| 2.9 | [Count the hidden work](specs/phase-2.md#29-count-the-hidden-work--2-days) |  |
| 2.10 | [Run it hard for an hour](specs/phase-2.md#210-run-it-hard-for-an-hour--4-days) |  |
| 2.11 | [Several writes as one](specs/phase-2.md#211-several-writes-as-one--4-days) |  |
| 2.12 | [The command for saving a batch](specs/phase-2.md#212-the-command-for-saving-a-batch--2-days) |  |
| 2.13 | [See one moment in time](specs/phase-2.md#213-see-one-moment-in-time--4-days) |  |
| 2.14 | [Skip files that cannot help](specs/phase-2.md#214-skip-files-that-cannot-help--5-days) |  |
| 2.15 | [Close Phase 2](specs/phase-2.md#215-close-phase-2--2-days) |  |

## Phase 3: measure

| Step | What | State |
|---|---|---|
| 3.1 | [Give every engine the same work](specs/phase-3-to-5.md#31-give-every-engine-the-same-work--4-days) |  |
| 3.2 | [Measure waiting honestly](specs/phase-3-to-5.md#32-measure-waiting-honestly--2-days) |  |
| 3.3 | [Something to compare with](specs/phase-3-to-5.md#33-something-to-compare-with--25-days) |  |
| 3.4 | [Eight experiments](specs/phase-3-to-5.md#34-eight-experiments--4-days) |  |

## Phase 4: try ideas from research

| Step | What | State |
|---|---|---|
| 4.1 | [Predict the pauses](specs/phase-3-to-5.md#41-predict-the-pauses--5-days) |  |
| 4.2 | [Slow down before stopping](specs/phase-3-to-5.md#42-slow-down-before-stopping--5-days) |  |
| 4.3 | [Keep data out of the cleaner's way](specs/phase-3-to-5.md#43-keep-data-out-of-the-cleaners-way--10-days) |  |
| 4.4 | [Better hints for busy files](specs/phase-3-to-5.md#44-better-hints-for-busy-files--3-days) |  |
| 4.5 | [Read bigger pieces](specs/phase-3-to-5.md#45-read-bigger-pieces--2-days) |  |

## Phase 5: show it

| Step | What | State |
|---|---|---|
| 5.1 | [A live view](specs/phase-3-to-5.md#51-a-live-view--3-days) |  |
| 5.2 | [A crash demo](specs/phase-3-to-5.md#52-a-crash-demo--1-day) |  |
| 5.3 | [A guide for running it](specs/phase-3-to-5.md#53-a-guide-for-running-it--15-days) |  |
| 5.4 | [Write it up](specs/phase-3-to-5.md#54-write-it-up--4-days) |  |
| 5.5 | [Release v1.0.0](specs/phase-3-to-5.md#55-release-v100--05-day) |  |

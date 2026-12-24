---
name: fix-bug
description: Fix a bug in Shale. Use when something returns wrong data, loses data, accepts damaged data, leaks a file or throws the wrong error, or when a task names a defect such as SH-11.
---

# Fix a bug

## 1. Read what is known

The [bug log](../../../documentation/bug-log.md) lists each open bug, how it was shown, and the step
that fixes it. Find that step in [`next.md`](../../../documentation/roadmap/next.md) and read its spec.
If the step fixes several bugs and you were asked for one, fix only that one and say what is left.

If the bug is not listed, you can still fix it. Step 2 shows whether it is real.

## 2. Write a test that fails

Put it beside the other tests for that class. Its name makes a claim, such as
`get_tenthByteOverflows_isCorruption`. Run it and read the failure. It must fail because of the bug,
not because of a typing mistake. Keep the failure message for the commit.

If you cannot make a test fail, you have not found the bug yet. Stop and say what you tried.

## 3. Fix the cause

- Make the smallest change that removes the cause.
- For damaged data, throw `CorruptionException` with the offset, the expected value and the found
  value.
- For a length read from disk, check that the file has that many bytes left. Do this while the length
  is still a `long`. Only then turn it into an `int` or make an array of that size.
- Do not hide the bug: no `catch (RuntimeException e)`, no retry, no special case for the test.

Look for the same mistake in the code around it. Fix it now only if it is part of the same task. If
not, show that it is real, add a row for it to the bug log in its own commit, and report it.

If the bug could lose saved data, also follow [`add-crash-test`](../add-crash-test/SKILL.md).

## 4. Test the edges

Add a test for the last good value and one for the first bad value. For a limit of 10, that is 10 and
11. The good one shows that the fix does not refuse valid data.

## 5. Update the bug log

If the bug is now fully fixed, take its row out of the table of open bugs. Then add an entry for it
below, in the form that the bug log describes: what was wrong, what it could have caused, how it was
found, and which test would now catch it. If part of it is left, keep the row and say in it what
remains.

## Done when

- The new test fails without the fix and passes with it.
- The bug log is up to date.
- [`finish-work`](../finish-work/SKILL.md) is done.

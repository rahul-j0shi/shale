---
name: change-file-format
description: Change the bytes Shale writes to disk. Use for a new field, a new file type, a new version of the log, table or manifest, or any change that makes the same data produce different bytes.
---

# Change what is written to disk

People's saved data outlives the code. New code must still read every old file, so this job has a fixed
order.

## 1. Check that the change is decided

Look for it in the spec and in the [decision records](../../../documentation/adr/README.md). If neither
describes these exact bytes, stop. Do not write the code. Give the owner a short proposal:

- what the new bytes are, and why they are needed;
- one other way to do it, and why it is worse;
- what happens to files that already exist.

If the owner agrees, write the decision record, and then go on.

## 2. Save the old format

The old version needs an example file under `shale-core/src/test/resources/golden/`, written by the old
code. If one is missing, make it now, before you change the writer, in its own commit. Never change
that file afterwards.

## 3. Describe the bytes

Update `format.md` in that package before the code: the table of bytes, one worked example in hex, and
a new row in the version history.

## 4. Write the code

- Raise `FORMAT_VERSION`. Never use a number twice.
- Keep the old reader. The version in the file decides which reader runs.
- Refuse a file whose version you do not know. Refuse it too if a byte kept for later use is not zero.
- Before you use a length, check that the file still has that many bytes left.

## 5. Test it

- The old example still reads, and gives the same data.
- A new example file for the new version. Work out its bytes from `format.md`, not with the new writer.
  Otherwise a mistake in the writer would be in the example too.
- Random data, written and read back, is unchanged.
- Flip every bit of a small file. Each time, Shale must report damage or still return the right data.
- Cut a small file at every byte. Shale must never return data that was not written.

## 6. Commit

Add both lines at the end of the commit message:

```
Format-Change: <format> v<N>: <what changed>
Reversible: no: on-disk format
```

## Done when

- `git diff origin/main -- '*/golden/*'` shows only new files.
- [`finish-work`](../finish-work/SKILL.md) is done.

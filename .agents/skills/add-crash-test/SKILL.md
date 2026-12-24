---
name: add-crash-test
description: Test that Shale keeps saved data when something goes wrong. Use for a crash, power loss, a failed or missing sync, a cut or damaged file, or when a change touches the order of writing, syncing, renaming or deleting files.
---

# Add a crash test

## 1. Name what goes wrong

Pick one kind of failure, and write it in the comment at the top of the test class. A test for one kind
says nothing about the others.

| What goes wrong | What is lost | How to test it |
|---|---|---|
| The program dies | Only what Shale had not yet handed to the operating system | Cut the log at every byte, as `ShaleCrashTest` does |
| The power fails | Everything not yet synced to the disk | `FaultInjectionEnv`, once it exists. See below |
| Bytes are damaged | Those bytes | Flip every bit of a small file |
| A sync fails | Unknown, so the engine must stop | `FaultInjectionEnv` |

`FaultInjectionEnv` pretends to be a disk that can fail. Step 1.13 builds it. If
`shale-core/src/testFixtures` does not exist yet, you cannot test a power cut or a failed sync. Say so.
Do not build a small copy of it.

## 2. Write the promise as a check

After the failure, open the database again and check both halves:

- **Nothing saved is missing.** Every write that Shale called saved is there. If the file was damaged,
  Shale may report the damage instead.
- **Nothing is made up.** If you wrote A, then B, then C, you may get back nothing, A, or A and B. You
  must never get back A and C, because B is missing.

Check both. An engine that forgets everything would pass the second one.

## 3. Try every place, not a random one

Keep the database small and fail at every byte, or at every file operation. If you must use random
data, print the seed when the test fails, so that it can be run again.

## 4. Check that the failure happened

If the failure never happens, the test passes and proves nothing. So a test about a full disk must also
check that the disk filled up.

## 5. Break the engine on purpose

Remove the sync that the test is about, or put a rename before the sync that it needs. The test must
now fail. If it still passes, it checks nothing, so fix the test. Then put the code back. Say in the
commit what you broke and what the test said.

## 6. Mark it

Add `@Tag("crash")`, so that it runs with `./gradlew crashTest`. No `Thread.sleep`, and no test that
passes or fails by the clock.

## Done when

- You saw the test fail on broken code and pass on the real code.
- The class comment names what goes wrong, and what the test does not cover.
- [`finish-work`](../finish-work/SKILL.md) is done.

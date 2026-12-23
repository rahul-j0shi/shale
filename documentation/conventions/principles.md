# Principles

Shale is a storage engine: software that remembers things for other programs. These are the ten rules it is
built by. Shale does not keep all of them yet, and the [bug log](../bug-log.md#open-defects) says where it
falls short.

Each rule starts with the reason, which anyone can follow. The part marked **In code** is for programmers.
You can ignore the numbers, such as N1. Older pages use them.

## Write the important parts ourselves (N1)

Shale exists to show how a storage engine works. If it used a ready-made one, there would be nothing to
learn from it.

**In code:** no library for skiplists, bloom filters, file formats, compression or key-value storage.
Ordinary JDK classes are fine. The build checks that `shale-core` has no runtime dependency.
[`java-style.md`](java-style.md) lists what is allowed.

## Old files must always open (N2)

People keep their data for years, and meanwhile the program gets new versions. A new Shale must be able to
open files that an old Shale wrote.

**In code:** a change to bytes on disk raises the version, updates the `format.md` beside the code, adds a
golden file and keeps the old reader. See [`on-disk-formats.md`](on-disk-formats.md).

## Never say "saved" too early (N3)

People stop worrying about something once they are told that it is saved. So when Shale says "saved", it must
be true, even if the power fails a moment later.

**In code:** anything that saves data takes a `Durability` or documents its promise. The line that makes the
data safe carries a `// DURABILITY:` comment.

## Never hide damage (N4)

A wrong answer is worse than no answer, because nobody notices it. So if a file is damaged, Shale must stop
and say where. It must not skip the damaged part, or guess what was there.

**In code:** a bad checksum or an impossible structure throws `CorruptionException`, with the file, the
offset, and what was expected and found.

## Say which part may change what (N5)

A program can do several things at once. If two parts of it change the same number at the same moment, the
number can end up wrong. So for everything that can change, the code says which part may change it, and when.

**In code:** a field is final, volatile, atomic or `@GuardedBy` a named lock. Otherwise its class is
`@NotThreadSafe` and names the thread that owns it. See
[`concurrency-and-resources.md`](concurrency-and-resources.md).

## Close what you open (N6)

A computer can have only so many files open at once. If a program never closes them, it runs out. So for
every open file, one part of the code has the job of closing it.

**In code:** shared tables are counted with `retain` and `release`. The same goes for memory outside the
heap. A `Cleaner` may report a leak, but nothing may depend on one.

## Never weaken a failing test (N7)

When a test fails, it is tempting to make the test easier. That only hides the problem. The exception is a
test that was wrong from the start.

**In code:** no disabled tests and no loosened checks. A test that is wrong is fixed in its own commit, which
says why.

## Tests never wait and hope (N8)

Some tests wait a second and hope that the work is finished by then. One day the computer is slow, and the
test fails although nothing is wrong. A Shale test controls what happens, and in what order. So it gives the
same result every time.

**In code:** no `Thread.sleep`. Time comes from the injected `Clock`, and randomness from a printed seed. See
[`testing.md`](testing.md).

## Say where an idea came from (N9)

Shale's code is its own, but most of its ideas come from other engines, research papers and books. The code
links to them, so that a reader can compare.

**In code:** a type that follows a known design links to it and says where Shale differs. Public types carry
full Javadoc. Internal types need a sentence or two and the link.

## One name for each thing (N10)

Two names for one thing make a reader wonder whether they are two things.

**In code:** use the word that the literature uses, and only that one. The glossary is in
[`naming.md`](naming.md).

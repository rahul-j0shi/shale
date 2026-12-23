# Principles

Ten rules that hold everywhere in Shale. The other pages in this folder give the detail. Older documents
cite these rules by number, so each heading keeps its old one. Code does not cite them.

## Core mechanisms are written by hand (N1)

No library that implements what this project is about: skiplists, bloom filters, storage formats,
compression, key-value stores. Ordinary JDK classes are fine. `shale-core` has no runtime dependency, and
the build checks it. The allowlist is in [`java-style.md`](java-style.md).

## A format never changes silently (N2)

A change to bytes on disk raises the version, updates the `format.md` beside the code, adds a golden file
and keeps the old version readable. See [`on-disk-formats.md`](on-disk-formats.md).

## Every write says what it guarantees (N3)

Anything that acknowledges a write takes a `Durability` or documents its guarantee. The line where data
becomes durable carries a `// DURABILITY:` comment. Nothing is acknowledged before its guarantee holds.

## Corruption is never hidden (N4)

A bad checksum or an impossible structure throws `CorruptionException` with the file, the offset, and the
expected and actual values. Nothing is skipped or repaired on the way.

## Every mutable field says who guards it (N5)

A field is final, volatile, atomic or `@GuardedBy` a named lock, or its class is `@NotThreadSafe` and names
the owning thread. See [`concurrency-and-resources.md`](concurrency-and-resources.md).

## Every file handle and off-heap block has an owner (N6)

Lifetimes are explicit. Shared tables are counted with `retain` and `release`. A `Cleaner` may report a
leak, and correctness never depends on one.

## A failing test is never weakened (N7)

No disabled test and no loosened assertion to get a green build. A wrong test is fixed in its own commit,
which says why it was wrong.

## Tests never sleep (N8)

Time comes from the injected `Clock`, order from the test, and randomness from a printed seed. See
[`testing.md`](testing.md).

## Known techniques name their source (N9)

A type that follows a paper, a book or another engine links to it, and says where Shale differs. Exported
types carry full Javadoc. Internal types need a sentence or two and the link.

## One name for each thing (N10)

Use the term the literature uses, and only that one. The glossary is in [`naming.md`](naming.md).

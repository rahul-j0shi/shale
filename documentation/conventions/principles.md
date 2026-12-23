# Principles

Ten rules hold everywhere in Shale. The other pages in this folder give the detail. Older documents cite
these rules by number, so each heading keeps its old one. Code does not.

## Write the core by hand (N1)

Building the engine is the point, so no library does it for us: no ready-made skiplist, bloom filter,
file format, compression or key-value store. Ordinary JDK classes are fine. `shale-core` has no runtime
dependency, and the build checks that. [`java-style.md`](java-style.md) lists what is allowed.

## Never change a file format in silence (N2)

People's data outlives the code. A change to bytes on disk raises the version, updates the `format.md`
beside the code, adds a golden file, and keeps the old version readable. See
[`on-disk-formats.md`](on-disk-formats.md).

## Say what every write guarantees (N3)

Anything that saves data takes a `Durability` or documents its promise. Never tell a caller that a write is
saved before it is. The line that makes it so carries a `// DURABILITY:` comment.

## Never hide damage (N4)

A bad checksum or an impossible structure throws `CorruptionException`, with the file, the offset, and
what was expected and found. Nothing is skipped or repaired on the way.

## Say who protects every changing field (N5)

A field is final, volatile, atomic or `@GuardedBy` a named lock. Otherwise its class is `@NotThreadSafe`
and names the thread that owns it. See [`concurrency-and-resources.md`](concurrency-and-resources.md).

## Give every file handle and memory block an owner (N6)

Someone is always responsible for closing it. Shared tables are counted with `retain` and `release`. A
`Cleaner` may report a leak, but nothing may depend on one.

## Never weaken a failing test (N7)

Do not disable a test or loosen a check to make the build pass. If the test itself is wrong, fix it in its
own commit and say why.

## Tests never sleep (N8)

A test controls its own clock, its own order and its own random seed, and prints that seed. See
[`testing.md`](testing.md).

## Name your source (N9)

A type that follows a paper, a book or another engine links to it and says where Shale differs. Public
types carry full Javadoc. Internal types need a sentence or two and the link.

## One name for each thing (N10)

Use the word that the literature uses, and only that one. The glossary is in [`naming.md`](naming.md).

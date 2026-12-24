# shale-bench: the speed tests

This module measures how fast Shale does things. It uses JMH, the usual Java tool for timing small
pieces of code. So far it holds one small benchmark. It shows that the setup works, and it says
nothing yet about how fast Shale is.

| Command | What it does |
|---|---|
| `./gradlew :shale-bench:jmh` | Runs every benchmark in full. Use this one for numbers you want to keep |
| `./gradlew :shale-bench:jmh -PjmhQuick` | Runs each one for a moment, to check that it still works. Ignore its numbers |
| `./gradlew :shale-bench:jmh -PjmhIncludes=Varints` | Runs only the benchmarks whose name matches |

| Benchmark | What it times |
|---|---|
| [`VarintsBenchmark`](src/jmh/java/dev/shale/bench/micro/VarintsBenchmark.java) | Turning one number into bytes and back, for numbers that take 1, 5 and 10 bytes |

**Why so few.** Shale has to be correct before it gets fast. Benchmarks of saving and reading arrive
just before the first change that is meant to make them faster. The comparison with other storage
engines comes last.

**The rule for speed changes.** A `perf` commit must carry a `Benchmark:` line with the numbers from
before and after ([commits.md §4](../documentation/conventions/commits.md#4-the-perf-rule)).

Other storage engines may be used here, only to compare with. Nothing that ships may depend on this
module ([ADR-0013](../documentation/adr/0013-shaledb-see-through-database.md)).

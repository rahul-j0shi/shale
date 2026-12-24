# 0025. Finish the storage engine first, and show its weak spots

- **Status:** Accepted
- **Date:** 2026-12-24
- **Milestone:** applies from M4.5
- **Reversible:** yes. It changes the order of the work and what the project shows first. It changes no
  file format and no public API.

This record amends [ADR-0013](0013-shaledb-see-through-database.md).

## Context

ADR-0013 aims for ShaleDB, a relational database with SQL, transactions and the PostgreSQL protocol.
The storage engine is only the bottom layer of that. The [completion plan](../roadmap/completion-plan.md) puts the whole of
it at 34 to 48 weeks of work, and only the engine's first milestones exist today.

Three things have become clear since then:
- **The plans outgrew the program.** The engine has about 2,000 lines of code. The pages about it have
  about 89,000 words, and almost half of them describe things that don't exist yet.
- **There was nothing to see.** By that plan, a visitor would have had nothing to try until late in the
  work.
- **The engine can lose data.** Two one-bit faults make saved entries vanish without a warning (SH-08 and
  SH-18 in the [bug log](../bug-log.md#open-defects)). A database on top of it would inherit them.

## Options considered

### A. Keep ADR-0013's order
Build the engine, then SQL, then the demo. The goal is the most ambitious one. But the result comes
last, and stopping early leaves half of a large promise.

### B. The engine alone, shown through benchmarks
Finish the engine and publish its speed. This is a complete project of a sensible size. But many
storage engines publish charts, and a chart says nothing to someone who doesn't write software.

### C. The engine first, shown through its own weak spots
Finish the engine. Build a page that runs the real engine, damages its log one bit at a time, and draws
each result as one square. Entries that vanish without a warning glow red, like a crack in rock. Then
fix the faults, and the same page shows the cracks close.

## Decision

**Option C.**
- The next release is the storage engine on its own.
- The crack picture is what Shale is known for. It comes first, and closing the cracks comes straight
  after it.
- SQL, transactions, the PostgreSQL protocol and the demo application become a later, optional phase.
  Their plans, D1 to D7, are kept.

The other parts of ADR-0013 stand: single node, hand-written mechanisms, no runtime dependencies in the
engine, and other storage engines only for comparison.

## Rationale

Anyone understands a crack at a glance, and an engineer can check that it is real, because the page runs
the engine's own code. It shows the project's weakest point first. That is unusual, and it makes the
later claims easier to believe. The picture is also a test: it covers every bit of a small log, so it
says when the repair is complete for that case.

Option A was the more interesting product. It lost on size, and on what a reader finds if the work stops
halfway. Option B is contained in option C. The speed measurements still happen, after the engine is safe.

## Consequences

**Positive:** there is something to see within the first weeks of work. Each phase ends in a result that
stands on its own. The repair of the two worst faults moves to the front.

**Negative:** the project no longer promises SQL. The page opens by showing that Shale can lose data, and
that stays true until the repair lands. The picture covers one flipped bit in one small log. It says
nothing about larger damage, power loss or speed, and the page must say so.

**Neutral:** the `StorageBackend` interface stays as it is, so the later phase can still be built on it.
The page needs a new module and a build tool. A separate record decides those.

**If we need to reverse this:** write a record that puts the SQL phase back. Nothing in the engine has
to change.

## References

- Pillai et al., "All File Systems Are Not Created Equal" (OSDI 2014), on testing what a crash can leave
  behind.
- LevelDB, `doc/log_format.md`: the log layout that Shale follows, whose header has the same weak spot.

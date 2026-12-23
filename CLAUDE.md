# Notes for AI tools

I use AI tools on this project, and these are the rules they follow here. People should start with
[`CONTRIBUTING.md`](CONTRIBUTING.md), which has the setup, the commands and the workflow.

**Shale is an LSM storage engine written from scratch in Java.** The implementation is the product, so
a library that already does the job is never the answer in `shale-core`.

## Before editing

- Read the [principles](documentation/conventions/principles.md), then the `package-info.java` and
  `format.md` of the package you are changing.
- Find the current milestone in the
  [completion plan](documentation/roadmap/completion-plan.md#10-status) and stay inside it. If a task
  needs later work, say so instead of building a placeholder.

## While working

- Work on a branch, one logical change per commit, with the test that fails first.
- Correct first, then measured, then fast. No optimisation without a benchmark before it.
- Comments say why, not what. No milestone, defect or rule numbers in code.
- Run `./gradlew build crashTest` before calling anything done, and report failures as they are.
- Commits carry only the owner's identity: no co-author trailer and no session link.

## Ask first

- Adding a dependency or a module
- Changing the public API or any byte on disk
- Anything unclear about durability, thread ownership or file lifetime
- Rewriting history or force-pushing

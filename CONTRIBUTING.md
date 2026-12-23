# Contributing

Shale is a personal project. Questions, bug reports and corrections are welcome as issues. Data loss is
the most useful thing to report: include the steps, and the database directory if you can.

## Set up

```bash
git clone https://github.com/rahul-j0shi/shale.git && cd shale
git config commit.template .gitmessage
git config core.hooksPath .githooks          # checks commits before each push
./scripts/bootstrap.sh                       # JDK 25 into .tools/, Linux x64 only
source scripts/env.sh                        # once per shell
./gradlew build
```

On macOS or ARM, install a JDK 25, set `JAVA_HOME`, and skip `bootstrap.sh` and `env.sh`. Everything
the scripts install lives in `.tools/`, so deleting that folder removes it.

## Make a change

1. Find the work. The [plan](documentation/roadmap/completion-plan.md#10-status) lists milestones in
   order, and the first unfinished one is next.
2. Cut a branch from `main` with a name such as `m06/leveled-compaction` or `fix/wal-torn-tail`.
   [Commits and branches](documentation/conventions/commits.md) has the pattern.
3. If the change touches bytes on disk, the public API or the module graph, write a
   [decision record](documentation/adr/README.md) first.
4. Write a test that fails, then the change.
5. Run `./gradlew build crashTest`.
6. Rebase on `main`, push the branch and open a pull request.

Changes land by rebasing and fast-forwarding `main` from the command line. GitHub's merge button is not
used, because it makes GitHub the committer.

## Before you push

- [ ] `./gradlew build crashTest` passes
- [ ] A fix includes a test that fails without it
- [ ] A claim about durability has a crash test
- [ ] A change to bytes on disk bumps the version, updates `format.md` and adds a golden file
- [ ] New mutable fields say what guards them
- [ ] No new dependency in `shale-core`

The [principles](documentation/conventions/principles.md) give the reasons. If a rule is unclear, fix the
rule in its own `docs` commit.

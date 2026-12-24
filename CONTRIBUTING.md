# Contributing

Shale is Rahul's personal project, and help is welcome.

## Found a problem, or have a question?

You do not need to write code. Write a message on the project's
[issues page](https://github.com/rahul-j0shi/shale/issues), and say what you did and what happened. You
need a free GitHub account for that. If Shale lost something that you saved, please tell us, because that
matters most.

Everyone can read these messages. So do not attach files from Shale if they hold anything private.

The rest of this page is for people who want to change the code.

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
the scripts install goes in `.tools/`, so deleting that folder removes it.

## Make a change

1. **Choose the work.** [What is next](documentation/roadmap/next.md) lists every step in order, and links
   to a page that says how to build it.
2. **Start a branch** from `main`, with a name such as `m06/leveled-compaction` or `fix/wal-torn-tail`.
   [Commits and branches](documentation/conventions/commits.md) explains the names.
3. **Write down a big decision first.** If the change touches bytes on disk, the public API or the module
   graph, it needs a [decision record](documentation/adr/README.md).
4. **Write a test that fails, then the change that makes it pass.** That shows the test really catches the
   problem.
5. **Commit it, then run every check:** `./scripts/check.sh`.
6. **Open a pull request** after rebasing on `main`.

The owner lands each change from the command line, by rebasing and fast-forwarding `main`. GitHub's merge
button is not used, because it records GitHub as the committer.

## Before you push

- [ ] `./scripts/check.sh` passes
- [ ] A fix includes a test that fails without it
- [ ] A claim about durability has a crash test
- [ ] A change to bytes on disk raises the version, updates `format.md` and adds a golden file, which is a
      saved example that every later version must still read
- [ ] New mutable fields say what guards them
- [ ] No new dependency in `shale-core`

The [principles](documentation/conventions/principles.md) give the reasons. If a rule is unclear, fix the
rule in its own `docs` commit.

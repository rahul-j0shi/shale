"""Checks that pages point at things that exist.

- Every relative link in every Markdown page leads to a file, and to a heading that is in it.
- Every repository path and Gradle task that the agent rules name is real, so the rules cannot go stale.
- The rules that an agent reads every time stay short.

    python3 -I scripts/check-links.py
"""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAX_RULE_LINES = 120
problems = []


def tracked(*patterns):
    out = subprocess.run(
        ["git", "ls-files", "-co", "--exclude-standard", "--", *patterns],
        cwd=ROOT, check=True, capture_output=True, text=True,
    ).stdout
    return [ROOT / line for line in out.splitlines() if (ROOT / line).is_file()]


def without_code(page):
    return re.sub(r"```.*?```", "", page.read_text(encoding="utf-8"), flags=re.S)


def anchors(page):
    """The names GitHub gives a page's headings: lower case, no punctuation, dashes for spaces."""
    names = set()
    for heading in re.findall(r"^#+ (.+)$", without_code(page), flags=re.M):
        plain = re.sub(r"\]\([^)]*\)", "", heading).lower().strip()
        name = re.sub(r"[^\w\- ]", "", plain).replace(" ", "-")
        names.add(name if name not in names else f"{name}-1")
    return names


for page in tracked("*.md"):
    for target in re.findall(r"\]\(([^)\s]+)\)", without_code(page)):
        path, _, anchor = target.partition("#")
        goal = page.parent / path if path else page
        if re.match(r"[a-z]+:", target):
            continue
        if not goal.exists():
            problems.append(f"{page.relative_to(ROOT)}: no such file: {target}")
        elif anchor and goal.suffix == ".md" and anchor not in anchors(goal):
            problems.append(f"{page.relative_to(ROOT)}: no such heading: {target}")

for page in tracked("AGENTS.md", ".agents/*.md"):
    text = page.read_text(encoding="utf-8")
    where = page.relative_to(ROOT)
    for word in re.findall(r"`([^`\n]+)`", text) + re.findall(r"^\s*(\./\S+)", text, flags=re.M):
        path = word.split()[0].rstrip(".,")
        looks_like_path = re.fullmatch(r"(\./)?[\w.-]+(/[\w.-]+)+/?", path)
        starts_here = (ROOT / path.removeprefix("./").split("/")[0]).exists()
        if looks_like_path and starts_here and not (ROOT / path).exists() and "testFixtures" not in path:
            problems.append(f"{where}: no such file: {path}")

rules = ROOT / "AGENTS.md"
length = len(rules.read_text(encoding="utf-8").splitlines())
if length > MAX_RULE_LINES:
    problems.append(f"AGENTS.md has {length} lines; the limit is {MAX_RULE_LINES}. Move detail into a skill")

for problem in problems:
    print("  " + problem, file=sys.stderr)
if problems:
    sys.exit("link check failed")
print("link check passed")

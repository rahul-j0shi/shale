#!/usr/bin/env bash
#
# Prepares a new clone for the owner or for a coding agent working for the owner. Safe to run again.
#
#   ./scripts/setup.sh
#
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# Every commit belongs to the owner. This overrides the name a coding tool sets for the whole machine.
git config user.name "Rahul Joshi"
git config user.email "rahuljoshi0925@gmail.com"
git config commit.template .gitmessage
git config core.hooksPath .githooks # runs the commit checks before each push

if [ "$(uname -s)-$(uname -m)" = "Linux-x86_64" ]; then
  ./scripts/bootstrap.sh
  echo "Now run: source scripts/env.sh"
else
  echo "Install a JDK 25 and set JAVA_HOME. Do not run bootstrap.sh or env.sh on this machine."
fi

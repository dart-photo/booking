#!/usr/bin/env bash
# Usage: release-branch.sh X.Y.Z N
# On top of the checked-out develop commit: merges origin/main, so the PR into main has no conflict,
# then commits the version. Does not push.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
name=${1:?version name} number=${2:?build number}
spec=app_flutter/pubspec.yaml
if ! git merge-base --is-ancestor origin/main HEAD; then
  strategy=()
  if [ -z "$(git tag --list 'v[0-9]*')" ]; then
    # Before the first release main got squashed copies of develop, which git sees as unrelated
    # edits. Keep develop's files, but only if main is exactly one of develop's past states.
    # A here-string, not a pipe: grep -q would close the pipe early and fail it under pipefail.
    trees=$(git log --format=%T)
    if ! grep -qx "$(git rev-parse 'origin/main^{tree}')" <<< "$trees"; then
      echo "main has changes that develop never had; bring them to develop first" >&2; exit 1
    fi
    strategy=(-s ours)
  fi
  git merge --no-ff ${strategy[@]+"${strategy[@]}"} -m "chore(release): merge main into v$name" origin/main
fi
sed "s/^version: .*/version: $name+$number/" "$spec" > "$spec.tmp" && mv "$spec.tmp" "$spec"
grep -qx "version: $name+$number" "$spec"
git diff --quiet -- "$spec" || git commit -m "chore(release): v$name" -- "$spec"

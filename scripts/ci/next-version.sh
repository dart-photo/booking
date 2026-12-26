#!/usr/bin/env bash
# Usage: next-version.sh patch|minor|major
# Prints name=X.Y.Z and number=N for the next release. The newest vX.Y.Z tag is the truth, not
# develop's pubspec.yaml; with no tag yet, the version in pubspec.yaml is released as it is.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
spec=app_flutter/pubspec.yaml
version_of() { sed -n 's/^version: *//p'; }
tag=$(git tag --list 'v[0-9]*' --sort=-v:refname | head -1)
if [ -n "$tag" ]; then current=$(git show "$tag:$spec" | version_of); else current=$(version_of < "$spec"); fi
[[ $current =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)$ ]] || { echo "not X.Y.Z+N: '$current'" >&2; exit 1; }
major=${BASH_REMATCH[1]} minor=${BASH_REMATCH[2]} patch=${BASH_REMATCH[3]} number=${BASH_REMATCH[4]}
case "${1:-}" in
  major) next="$((major + 1)).0.0" ;;
  minor) next="$major.$((minor + 1)).0" ;;
  patch) next="$major.$minor.$((patch + 1))" ;;
  *) echo "usage: next-version.sh patch|minor|major" >&2; exit 2 ;;
esac
if [ -n "$tag" ]; then number=$((number + 1)); else next="$major.$minor.$patch"; fi
printf 'name=%s\nnumber=%s\n' "$next" "$number"

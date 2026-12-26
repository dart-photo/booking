#!/usr/bin/env bash
# Usage: merge-coverage.sh <directory with *.info> <out.xml>
# Adds up the shards' lcov files, leaves generated code out, writes Cobertura XML. Needs lcov 2 and pipx.
set -euo pipefail
dir=${1:?directory} out=${2:?output file}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
args=()
while IFS= read -r f; do args+=(-a "$f"); done < <(find "$dir" -name '*.info' -size +0 | sort)
[ ${#args[@]} -gt 0 ] || { echo "no coverage in $dir" >&2; exit 1; }
lcov -q "${args[@]}" -o "$work/all.info"
lcov -q -r "$work/all.info" '*.g.dart' '*.freezed.dart' 'lib/l10n/*' --ignore-errors unused -o "$work/app.info"
pipx run lcov-cobertura==2.1.1 "$work/app.info" --base-dir . --output "$out"
[ -s "$out" ]

#!/usr/bin/env bash
# vehicle-class: in-repo-pipeline
# check-instruction-size.sh — warn when a main agent instruction file outgrows
# its limit. Every session loads these files, so each added line costs every
# session. Warns only: exit 0 when over, 2 when it cannot measure.
#
#   (default)   files as they are in the working tree
#   --staged    the staged version, and only files changed in this commit
#
# When it fires, move detail to a file read on demand and follow Standard 03
# requirement 10 (list the rules removed). Raise a limit here only on purpose.
set -euo pipefail

LIMITS=("AGENTS.md:18000") # path:bytes

mode="${1:-}"
[[ -z "$mode" || "$mode" == --staged ]] || { echo "usage: check-instruction-size.sh [--staged]" >&2; exit 2; }
cd "$(git rev-parse --show-toplevel)"

for entry in "${LIMITS[@]}"; do
  file="${entry%:*}"; limit="${entry##*:}"
  if [[ "$mode" == --staged ]]; then
    changed="$(git diff --cached --name-only --diff-filter=ACMR -- "$file")"
    [[ -n "$changed" ]] || continue
    size="$(git cat-file -s ":$file")" || { echo "ERROR: cannot measure staged $file" >&2; exit 2; }
  else
    [[ -r "$file" ]] || { echo "ERROR: cannot read $file" >&2; exit 2; }
    size="$(wc -c < "$file")"
  fi
  if (( size > limit )); then
    echo "WARNING: $file is $size bytes, over its $limit limit. Move detail to a file read on demand (Standard 03, requirement 10)." >&2
  else
    echo "Instruction size check passed ($file: $size of $limit bytes)."
  fi
done

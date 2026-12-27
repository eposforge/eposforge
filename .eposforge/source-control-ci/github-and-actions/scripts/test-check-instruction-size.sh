#!/usr/bin/env bash
# vehicle-class: in-repo-pipeline
# test-check-instruction-size.sh — no LLM, no network. Exercises the
# instruction-size warning against throwaway git trees. The limit is read from
# the checker's own output, so changing it does not break these fixtures.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$SCRIPT_DIR/check-instruction-size.sh"
PASS=0
FAIL=0
TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

ok()  { PASS=$((PASS+1)); printf '  ok    %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '        %s\n' "$2"; }

# run <repo> <cmd...>: sets OUT (stdout+stderr) and RC
run() {
  local d="$1"; shift
  RC=0
  OUT="$(cd "$d" && "$@" 2>&1)" || RC=$?
}

detail() { printf 'rc=%s: %s' "$RC" "$(printf '%s' "$OUT" | tail -3)"; }

# quiet <label>: exit 0 and no warning
quiet() {
  if [[ "$RC" == 0 && "$OUT" != *WARNING* ]]; then ok "$1"; else bad "$1" "$(detail)"; fi
}

# warns <label> <size>: exit 0, warning names the file and its size
warns() {
  if [[ "$RC" == 0 ]] && grep -E 'WARNING.*AGENTS\.md' <<<"$OUT" | grep -qw -- "$2"; then
    ok "$1"
  else
    bad "$1" "$(detail)"
  fi
}

refuses() {
  if [[ "$RC" != 0 ]]; then ok "$1"; else bad "$1" "$(detail)"; fi
}

mk_repo() {
  local d="$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.email "is-test@example.test"
  git -C "$d" config user.name "is-test"
  git -C "$d" config commit.gpgsign false
  git -C "$d" config core.hooksPath .git/hooks
  git -C "$d" checkout -q -b main
  git -C "$d" commit -q --allow-empty -m "root"
}

fill() { head -c "$2" /dev/zero | tr '\0' 'x' > "$1"; }

REPO="$TMP/repo1"
mk_repo "$REPO"
fill "$REPO/AGENTS.md" 1
run "$REPO" "$CHECK"
LIMIT="$(grep -oE 'of [0-9]+ bytes' <<<"$OUT" | grep -oE '[0-9]+' | head -1 || true)"
if [[ -z "$LIMIT" ]]; then
  bad "checker reports its limit ('<size> of <limit> bytes')" "$(detail)"
  printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
  exit 1
fi
OVER=$((LIMIT + 1))

echo "== working tree: at or under the limit is quiet, one byte over warns"
quiet "under the limit => exit 0, no warning"
fill "$REPO/AGENTS.md" "$LIMIT"
run "$REPO" "$CHECK"
quiet "exactly at the limit => exit 0, no warning"
fill "$REPO/AGENTS.md" "$OVER"
run "$REPO" "$CHECK"
warns "one byte over => warning with file and size, still exit 0" "$OVER"

echo "== --staged measures what is staged, not the working tree"
REPO2="$TMP/repo2"
mk_repo "$REPO2"
fill "$REPO2/AGENTS.md" "$OVER"
git -C "$REPO2" add AGENTS.md
fill "$REPO2/AGENTS.md" 10
run "$REPO2" "$CHECK" --staged
warns "staged over, working tree small => warning, exit 0" "$OVER"
fill "$REPO2/AGENTS.md" "$LIMIT"
git -C "$REPO2" add AGENTS.md
fill "$REPO2/AGENTS.md" "$OVER"
run "$REPO2" "$CHECK" --staged
quiet "staged at the limit, working tree over => quiet"

echo "== --staged is silent when AGENTS.md is not part of the commit"
git -C "$REPO2" add AGENTS.md
git -C "$REPO2" commit -q -m "oversized, already committed"
printf 'other\n' > "$REPO2/other.txt"
git -C "$REPO2" add other.txt
fill "$REPO2/AGENTS.md" $((OVER + 5))
run "$REPO2" "$CHECK" --staged
if [[ "$RC" == 0 && -z "$OUT" ]]; then ok "AGENTS.md not staged => no output, exit 0"; else bad "AGENTS.md not staged => no output, exit 0" "$(detail)"; fi

echo "== cannot measure, or bad argument => non-zero"
REPO3="$TMP/repo3"
mk_repo "$REPO3"
run "$REPO3" "$CHECK"
refuses "AGENTS.md missing => non-zero"
fill "$REPO3/AGENTS.md" 10
run "$REPO3" "$CHECK" --bogus
refuses "unknown argument => non-zero"

echo "== pre-commit hook runs the check and is not failed by it"
# The real hook and size checker; the hook's other checkers are stubbed to pass,
# so only the size check can affect the result.
REPO4="$TMP/repo4"
mk_repo "$REPO4"
DEST="$REPO4/.eposforge/source-control-ci/github-and-actions/scripts"
mkdir -p "$DEST"
for name in $(grep -oE 'check-[a-z-]+\.(sh|py)' "$SCRIPT_DIR/hooks/pre-commit" | sort -u); do
  printf '#!/usr/bin/env bash\nexit 0\n' > "$DEST/$name"
  chmod +x "$DEST/$name"
done
cp -p "$CHECK" "$DEST/check-instruction-size.sh"
cp "$SCRIPT_DIR/hooks/pre-commit" "$REPO4/.git/hooks/pre-commit"
chmod +x "$REPO4/.git/hooks/pre-commit"
fill "$REPO4/AGENTS.md" "$OVER"
git -C "$REPO4" add AGENTS.md
run "$REPO4" git commit -q -m "oversized AGENTS.md"
warns "commit of an oversized AGENTS.md => warning shown, commit succeeds" "$OVER"

echo
printf '%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]] || exit 1

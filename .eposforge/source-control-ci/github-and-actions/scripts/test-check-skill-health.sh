#!/usr/bin/env bash
# vehicle-class: in-repo-pipeline
# test-check-skill-health.sh — no LLM, no network. Exercises the skill health
# checker against throwaway git trees: each named check fires on its case and is
# quiet beside it, a check that cannot run says so, nothing is edited, and a
# warning never blocks a commit.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHECK="$SCRIPT_DIR/check-skill-health.py"
PASS=0
FAIL=0
TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 PYTHONDONTWRITEBYTECODE=1

ok()  { PASS=$((PASS+1)); printf '  ok    %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '        %s\n' "$2"; return 0; }

if [[ ! -x "$CHECK" ]]; then
  bad "the checker exists and is executable" "the pre-commit hook refuses every commit without it"
  printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
  exit 1
fi

# run <repo> <cmd...>: sets OUT (stdout+stderr) and RC
run() {
  local d="$1"; shift
  RC=0
  OUT="$(cd "$d" && "$@" 2>&1)" || RC=$?
}

detail() { printf 'rc=%s: %s' "$RC" "$(printf '%s' "$OUT" | tail -4)"; }

# silent <label>: exit 0 and no output at all
silent() { if [[ "$RC" == 0 && -z "$OUT" ]]; then ok "$1"; else bad "$1" "$(detail)"; fi; }

# warns <label> <check> <path> [text]: exit 0 and exactly one warning, of this check, naming the path
warns() {
  if [[ "$RC" == 0 && "$(grep -c WARNING <<<"$OUT")" == 1 ]] && grep -F "WARNING: $2: $3" <<<"$OUT" | grep -qF -- "${4:-}"; then
    ok "$1"
  else
    bad "$1" "$(detail)"
  fi
}

# has / lacks <label> <text>: exit 0, the text is (not) in the output
has()   { if [[ "$RC" == 0 && "$OUT" == *"$2"* ]]; then ok "$1"; else bad "$1" "$(detail)"; fi; }
lacks() { if [[ "$RC" == 0 && "$OUT" != *"$2"* ]]; then ok "$1"; else bad "$1" "$(detail)"; fi; }

# cannot <label>: exit 2 and a reason, never a clean result
cannot() { if [[ "$RC" == 2 && -n "$OUT" ]]; then ok "$1"; else bad "$1" "$(detail)"; fi; }

mk_repo() {
  local d="$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.email "sh-test@example.test"
  git -C "$d" config user.name "sh-test"
  git -C "$d" config commit.gpgsign false
  git -C "$d" config core.hooksPath .git/hooks
  git -C "$d" checkout -q -b main
  git -C "$d" commit -q --allow-empty -m "root"
}

HEAD_BLOCK=$'---\nname: sample\ndescription: a made-up skill\n---\n'

# put <file> <body>: a skill with good frontmatter
put() { mkdir -p "$(dirname "$1")"; printf '%s%s\n' "$HEAD_BLOCK" "$2" > "$1"; }

# sized <file> <bytes>: a healthy skill of exactly that size
sized() {
  mkdir -p "$(dirname "$1")"
  printf '%s' "$HEAD_BLOCK" > "$1"
  head -c $(($2 - ${#HEAD_BLOCK})) /dev/zero | tr '\0' 'x' >> "$1"
}

save() { git -C "$1" add -A; git -C "$1" commit -q -m "${2:-fixture}"; }

echo "== healthy skills are silent, in every mode"
R="$TMP/healthy"
mk_repo "$R"
BODY=$'See [the notes](notes.md#part), [a site](https://example.test/x.md), [below](#here).\n```\n[not a link](gone.md)\n```'
put "$R/skills/alpha/SKILL.md" "$BODY"
echo notes > "$R/skills/alpha/notes.md"
put "$R/.claude/skills/alpha/SKILL.md" "Read \`skills/alpha/SKILL.md\`, the canonical skill, and follow it."
mkdir -p "$R/.agents/skills/alpha" "$R/.codex/skills"
cp "$R/skills/alpha/SKILL.md" "$R/.agents/skills/alpha/SKILL.md"
cp "$R/skills/alpha/notes.md" "$R/.agents/skills/alpha/notes.md"
ln -s ../../skills/alpha "$R/.codex/skills/alpha"
git -C "$R" add -A
run "$R" "$CHECK" --staged;                 silent "--staged: skill, pointer, identical copy and link"
save "$R"
run "$R" "$CHECK";                          silent "whole tree"
run "$R" "$CHECK" --changed-against HEAD~1; silent "--changed-against"
run "$R" "$CHECK" --commits HEAD~1..HEAD;   silent "--commits"
run "$R" "$CHECK" --surface "$R/.codex/skills"; silent "--surface"
run "$R" "$CHECK" --json
if [[ "$RC" == 0 ]] && python3 -c 'import json,sys; sys.exit(json.loads(sys.argv[1]) != [])' "$OUT"; then
  ok "--json: an empty list"; else bad "--json: an empty list" "$(detail)"; fi

echo "== frontmatter"
R="$TMP/front"
mk_repo "$R"
F="$R/skills/alpha/SKILL.md"
put "$F" "Steps."
save "$R"
front() { printf '%s' "$2" > "$F"; run "$R" "$CHECK"; warns "$1" frontmatter skills/alpha/SKILL.md "${3:-}"; }
front "no opening block" $'# Title\n'
front "block never closed" $'---\nname: a\ndescription: b\n'
front "no name" $'---\ndescription: b\n---\nx\n' name
front "no description" $'---\nname: a\n---\nx\n' description
front "empty description" $'---\nname: a\ndescription:\n---\nx\n' description
front "unreadable: unquoted colon in a value" $'---\nname: a\ndescription: use this: always\n---\nx\n'
printf -- '---\nname: a\ndescription: >-\n  folded: text\n  on two lines\n---\nx\n' > "$F"
run "$R" "$CHECK"; silent "a folded description is fine"

echo "== broken-link"
put "$F" "See [the guide](references/guide.md)."
run "$R" "$CHECK"; warns "a relative link to a missing file" broken-link skills/alpha/SKILL.md references/guide.md
mkdir -p "$R/skills/alpha/references"; echo g > "$R/skills/alpha/references/guide.md"
run "$R" "$CHECK"; silent "the same link once the file is there"
save "$R"
git -C "$R" rm -q skills/alpha/references/guide.md
run "$R" "$CHECK" --staged; warns "--staged: a commit that deletes a file an untouched skill links to" broken-link skills/alpha/SKILL.md

echo "== broken-projection and drifted-copy"
R="$TMP/proj"
mk_repo "$R"
put "$R/skills/alpha/SKILL.md" "Canonical steps."
P=.claude/skills/alpha/SKILL.md
put "$R/$P" "Load the canonical skill at \`skills/moved/SKILL.md\`."
git -C "$R" add -A
run "$R" "$CHECK"; warns "a pointer to a path that is not there" broken-projection "$P" skills/moved/SKILL.md
put "$R/$P" "Older steps."
run "$R" "$CHECK"; warns "a short copy that differs and points nowhere" drifted-copy "$P"
put "$R/$P" "Load \`skills/alpha/SKILL.md\`. $(head -c 5000 /dev/zero | tr '\0' 'x')"
run "$R" "$CHECK"; warns "a long copy that differs, though it names the canonical" drifted-copy "$P"
cp "$R/skills/alpha/SKILL.md" "$R/$P"
save "$R"
put "$R/skills/alpha/SKILL.md" "Canonical steps, changed."
git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "--staged: editing only the canonical leaves its copy behind" drifted-copy "$P"
R="$TMP/orphan"
mk_repo "$R"
put "$R/skills/alpha/SKILL.md" "Canonical steps."
put "$R/$P" "Load the canonical skill: [alpha](../../../skills/alpha/SKILL.md)."
save "$R"
git -C "$R" rm -q -r skills/alpha
run "$R" "$CHECK" --staged; warns "--staged: a pointer whose canonical is deleted" broken-projection "$P"

echo "== a committed link is a projection too"
R="$TMP/linked"
mk_repo "$R"
put "$R/skills/alpha/SKILL.md" "Canonical steps."
put "$R/skills/beta/SKILL.md" "Canonical steps."
mkdir -p "$R/.claude/skills/beta"
ln -s ../../skills/alpha "$R/.claude/skills/alpha"
ln -s ../../../skills/beta/SKILL.md "$R/.claude/skills/beta/SKILL.md"
git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "--staged: links to a folder and to a file, both good"
save "$R"
run "$R" "$CHECK"; silent "whole tree: the same links"
git -C "$R" rm -q -r skills/alpha
run "$R" "$CHECK" --staged; warns "--staged: a linked folder whose canonical is deleted" broken-projection .claude/skills/alpha
git -C "$R" commit -q -m "Removed alpha."
run "$R" "$CHECK"; warns "whole tree: a linked folder that leads nowhere" broken-projection .claude/skills/alpha
git -C "$R" rm -q .claude/skills/alpha
git -C "$R" rm -q -r skills/beta
git -C "$R" commit -q -m "Removed beta and the alpha link."
run "$R" "$CHECK"; warns "whole tree: a linked SKILL.md that leads nowhere" broken-projection .claude/skills/beta

echo "== --surface"
S="$TMP/surface"
mkdir -p "$S" "$TMP/target/empty" "$TMP/target/good"
put "$TMP/target/good/SKILL.md" "Steps."
ln -s "$TMP/target/good" "$S/good"
run "$TMP" "$CHECK" --surface "$S"; silent "outside a repository, a good link"
ln -s "$TMP/target/none" "$S/gone"
run "$TMP" "$CHECK" --surface "$S"; warns "a link that leads nowhere" broken-projection "$S/gone"
rm "$S/gone"; ln -s "$TMP/target/empty" "$S/hollow"
run "$TMP" "$CHECK" --surface "$S"; warns "a link to a folder with no SKILL.md" broken-projection "$S/hollow"

echo "== size-over and size-growth boundaries"
R="$TMP/size"
mk_repo "$R"
F="$R/skills/alpha/SKILL.md"
sized "$F" 9000
save "$R"
sized "$F" 10000; git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "exactly 10,000 bytes"
sized "$F" 10001; git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "10,001 bytes, was 9,000" size-over skills/alpha/SKILL.md 10001
printf '%s' "$HEAD_BLOCK" > "$F"
run "$R" "$CHECK" --staged; warns "--staged reads the staged text, not the smaller working copy" size-over skills/alpha/SKILL.md 10001
git -C "$R" add -A
sized "$F" 20000
run "$R" "$CHECK" --staged; silent "--staged ignores an unstaged larger working copy"
sized "$F" 10001; save "$R"
sized "$F" 11000; git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "already over, small growth: not the first time"
sized "$F" 5000; save "$R"
sized "$F" 5999; git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "one byte under 20% growth"
sized "$F" 6000; git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "exactly 20% growth" size-growth skills/alpha/SKILL.md 5000
git -C "$R" commit -q -m "Grew."
run "$R" "$CHECK" --changed-against HEAD~1; warns "--changed-against compares with that revision" size-growth skills/alpha/SKILL.md
run "$R" "$CHECK"; silent "whole tree without baselines: no growth to judge"
echo '{"skills/alpha/SKILL.md": 5000}' > "$TMP/base.json"
run "$R" "$CHECK" --baselines "$TMP/base.json"; warns "--baselines: 20% over the accepted size" size-growth skills/alpha/SKILL.md
echo '{"skills/alpha/SKILL.md": 5001}' > "$TMP/base.json"
run "$R" "$CHECK" --baselines "$TMP/base.json"; silent "--baselines: just under"
echo '{"skills/alpha/SKILL.md": 5000}' > "$TMP/base.json"
run "$R" "$CHECK" --baselines "$TMP/base.json" --json
if [[ "$RC" == 0 ]] && python3 -c '
import json, sys
f, = json.loads(sys.argv[1])
sys.exit((f["check"], f["path"], f["size"], f["baseline"]) != ("size-growth", "skills/alpha/SKILL.md", 6000, 5000))' "$OUT"; then
  ok "--json: the finding with its sizes"; else bad "--json: the finding with its sizes" "$(detail)"; fi
sized "$R/skills/beta/SKILL.md" 10001; git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "a new skill over the limit" size-over skills/beta/SKILL.md

echo "== description-size"
R="$TMP/description"
mk_repo "$R"
F="$R/skills/alpha/SKILL.md"
mkdir -p "$(dirname "$F")"
# described <characters> [letter]: a skill whose description is that long
described() {
  local d; d="$(printf "%${1}s" '')"
  printf -- '---\nname: sample\ndescription: %s\n---\nx\n' "${d// /${2:-d}}" > "$F"
}
described 1024; git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "exactly 1,024 characters"
described 1024 é
run "$R" "$CHECK"; silent "characters are counted, not bytes"
described 1025; git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "--staged: 1,025 characters" description-size skills/alpha/SKILL.md 1025
run "$R" "$CHECK"; warns "whole tree: 1,025 characters" description-size skills/alpha/SKILL.md 1025
save "$R"
echo readme > "$R/README.md"; git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "--staged: a commit that does not touch the skill"
HALF="$(printf '%600s' '' | tr ' ' d)"
printf -- '---\nname: sample\ndescription: >-\n  %s\n  %s\n---\nx\n' "$HALF" "$HALF" > "$F"
run "$R" "$CHECK"; warns "a folded description is counted whole" description-size skills/alpha/SKILL.md 1201
printf -- '---\nname: sample\ndescription: short\nnotes: %s%s\n---\n%s%s\n' "$HALF" "$HALF" "$HALF" "$HALF" > "$F"
run "$R" "$CHECK"; silent "other long text is not a description"

echo "== unlinked-reference"
R="$TMP/unlinked"
mk_repo "$R"
F="$R/skills/alpha/SKILL.md"
REFS="$R/skills/alpha/references"
mkdir -p "$REFS/deep" "$R/skills/alpha/scripts" "$R/references"
put "$F" $'At step 2 read [the guide](references/guide.md).\nFor tables, `references/deep/tables.md`.'
echo g > "$REFS/guide.md"; echo t > "$REFS/deep/tables.md"
echo s > "$R/skills/alpha/scripts/tool.sh"; echo o > "$R/references/other.md"
git -C "$R" add -A
run "$R" "$CHECK" --staged; silent "linked, named in a subfolder, and files outside the skill's references/"
save "$R"
echo n > "$REFS/draft.md"
run "$R" "$CHECK"; silent "a file not in Git yet"
echo "Then stop." >> "$F"; git -C "$R" add -A
run "$R" "$CHECK" --staged; warns "--staged: an edited skill with a new reference file it never names" unlinked-reference skills/alpha/SKILL.md draft.md
save "$R"
run "$R" "$CHECK"; warns "whole tree: the same file" unlinked-reference skills/alpha/SKILL.md draft.md
echo "See draft.md" >> "$REFS/guide.md"
run "$R" "$CHECK"; warns "named only by another reference file" unlinked-reference skills/alpha/SKILL.md draft.md
echo 'If it is a draft, read `references/draft.md`.' >> "$F"
run "$R" "$CHECK"; silent "once SKILL.md names it"
echo s > "$REFS/style-guide.md"; git -C "$R" add -A
put "$F" $'Read `references/style-guide.md`, `references/draft.md` and `references/deep/tables.md`.'
run "$R" "$CHECK"; warns "guide.md is not named by naming style-guide.md" unlinked-reference skills/alpha/SKILL.md guide.md
git -C "$R" rm -q -f skills/alpha/references/style-guide.md
put "$F" "Steps only."; git -C "$R" add -A
run "$R" "$CHECK"
if [[ "$RC" == 0 && "$(grep -c 'WARNING: unlinked-reference: skills/alpha/SKILL.md' <<<"$OUT")" == 3 ]]; then
  ok "one warning for each file not named"; else bad "one warning for each file not named" "$(detail)"; fi

echo "== removal-account and eval-not-run"
R="$TMP/message"
mk_repo "$R"
F="$R/skills/alpha/SKILL.md"
put "$F" "$(seq -f 'rule %g' 1 30)"
save "$R"
put "$F" "$(seq -f 'rule %g' 1 27)"; git -C "$R" add -A
M="$TMP/msg"
message() { printf '%s\n' "$1" > "$M"; run "$R" "$CHECK" --message "$M"; }
message "Tidy the skill";               warns "a cut the message does not mention" removal-account skills/alpha/SKILL.md
message $'Tidy the skill\n# removed: x'; warns "a comment line in the message does not count" removal-account skills/alpha/SKILL.md
message "Removed rules 28 to 30: the tool does that now"; silent "a cut the message accounts for"
git -C "$R" commit -q -m "Tidy the skill"
run "$R" "$CHECK" --commits HEAD~1..HEAD; warns "--commits: the same cut, already committed" removal-account skills/alpha/SKILL.md "commit $(git -C "$R" rev-parse --short=12 HEAD)"
put "$F" "$(seq -f 'rule %g' 1 29)"; git -C "$R" add -A
message "Two more rules"; silent "an edit that only adds"
git -C "$R" commit -q -m "Two more rules"
mkdir -p "$R/skills/alpha/evals/one"; echo case > "$R/skills/alpha/evals/one/prompt.md"
save "$R" "A case"
put "$F" "$(seq -f 'rule %g' 1 31)"; git -C "$R" add -A
message "More rules";                                warns "a skill with eval cases, message silent on them" eval-not-run skills/alpha/SKILL.md
message "More rules. Evals not run: no budget.";     silent "the message says why they did not run"
git -C "$R" commit -q -m "More rules"
run "$R" "$CHECK" --commits HEAD~1..HEAD; warns "--commits: evals not mentioned" eval-not-run skills/alpha/SKILL.md

echo "== --commits ignores a small equal rewording; --message does not"
R2="$TMP/reword"
mk_repo "$R2"
F2="$R2/skills/alpha/SKILL.md"
put "$F2" "$(seq -f 'rule %g' 1 30)"
save "$R2"
sed -i -E 's/^rule ([1-9])$/step \1/' "$F2"; git -C "$R2" add -A   # 9 lines for 9
echo "Reword" > "$M"
run "$R2" "$CHECK" --message "$M"; warns "nine lines reworded, at commit time" removal-account skills/alpha/SKILL.md
git -C "$R2" commit -q -m "Reword"
run "$R2" "$CHECK" --commits HEAD~1..HEAD; silent "nine lines reworded, already committed"
sed -i -E 's/^rule (1[0-9])$/step \1/' "$F2"; save "$R2" "Reword more"   # 10 for 10
run "$R2" "$CHECK" --commits HEAD~1..HEAD; warns "ten lines reworded, already committed" removal-account skills/alpha/SKILL.md

echo "== cannot check => exit 2, never a clean result"
mkdir -p "$TMP/plain"
run "$TMP/plain" env GIT_CEILING_DIRECTORIES="$TMP" "$CHECK"; cannot "not a repository"
run "$R" "$CHECK" --changed-against no-such-ref;  cannot "unknown revision"
run "$R" "$CHECK" --commits no-such-ref..HEAD;    cannot "unknown commit range"
run "$R" "$CHECK" --message "$TMP/no-message";    cannot "no message file"
run "$R" "$CHECK" --surface "$TMP/no-folder";     cannot "no skills folder"
run "$R" "$CHECK" --surface "$S" --surface "$TMP/no-folder"; cannot "one of two skills folders missing"
run "$R" "$CHECK" --baselines "$TMP/no-file";     cannot "no baselines file"
echo '{"skills/alpha/SKILL.md": "big"}' > "$TMP/base.json"
run "$R" "$CHECK" --baselines "$TMP/base.json";   cannot "baselines that are not sizes"
run "$R" "$CHECK" --bogus;                        cannot "unknown argument"

echo "== it only reports"
state() { (cd "$1" && git status --porcelain && find . -path ./.git -prune -o -type f -print0 | sort -z | xargs -0 sha1sum); }
put "$F" "Broken [link](gone.md)."; git -C "$R" add -A
BEFORE="$(state "$R")"
run "$R" "$CHECK"; has "control: there is something to report" broken-link
run "$R" "$CHECK" --staged
run "$R" "$CHECK" --message "$M"
if [[ "$(state "$R")" == "$BEFORE" ]]; then ok "no file changed"; else bad "no file changed"; fi

echo "== the real pre-commit and commit-msg hooks warn and do not block"
# The hook's other checkers are stubbed to pass, so only skill health can speak.
R="$TMP/hooks"
mk_repo "$R"
DEST="$R/.eposforge/source-control-ci/github-and-actions/scripts"
mkdir -p "$DEST"
for name in $(grep -oE 'check-[a-z-]+\.(sh|py)' "$SCRIPT_DIR/hooks/pre-commit" | sort -u); do
  printf '#!/usr/bin/env bash\nexit 0\n' > "$DEST/$name"
  chmod +x "$DEST/$name"
done
cp -p "$CHECK" "$DEST/check-skill-health.py"
F="$R/skills/alpha/SKILL.md"
put "$F" "$(seq -f 'rule %g' 1 20)"
mkdir -p "$R/skills/alpha/evals/one"; echo case > "$R/skills/alpha/evals/one/prompt.md"
save "$R"
for h in pre-commit commit-msg; do cp "$SCRIPT_DIR/hooks/$h" "$R/.git/hooks/$h"; chmod +x "$R/.git/hooks/$h"; done
put "$F" $'rule 1\nSee [the guide](gone.md).'
git -C "$R" add -A
WAS="$(git -C "$R" rev-parse HEAD)"
run "$R" git commit -q -m "Shorter"
has "pre-commit: the broken link is shown" "WARNING: broken-link: skills/alpha/SKILL.md"
has "commit-msg: the unaccounted cut is shown" "WARNING: removal-account: skills/alpha/SKILL.md"
has "commit-msg: the silent evals are shown" "WARNING: eval-not-run: skills/alpha/SKILL.md"
if [[ "$(git -C "$R" rev-parse HEAD)" != "$WAS" && -z "$(git -C "$R" status --porcelain)" ]]; then
  ok "the commit was made"; else bad "the commit was made" "$(detail)"; fi
put "$F" "rule 1"; git -C "$R" add -A
run "$R" git commit -q -m "Removed the link to a guide that is gone. Evals not run: wording only."
lacks "a healthy edit with a full account commits without a warning" WARNING

echo
printf '%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]] || exit 1

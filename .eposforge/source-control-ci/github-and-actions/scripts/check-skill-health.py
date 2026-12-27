#!/usr/bin/env python3
# vehicle-class: in-repo-pipeline
"""check-skill-health.py -- free, deterministic checks on SKILL.md files.

Reports; never edits a skill and never fails a build because of a finding.
Silent when there is nothing to say.

  check-skill-health.py                         every skill in the working tree
  check-skill-health.py --staged                skills in this commit (staged text)
  check-skill-health.py --changed-against REF   skills changed since REF
  check-skill-health.py --message FILE          staged edit against its commit message
  check-skill-health.py --commits A..B          edits already committed
  check-skill-health.py --surface DIR           installed links in a skills folder
                                                (repeatable; no repository needed)

  --baselines FILE   JSON {"path": bytes}: accepted sizes. Without it, --staged
                     and --changed-against compare with the previous version.
  --json             findings as JSON on stdout, for a program that collects them

Checks
  frontmatter        opening block missing, unreadable, or without name/description
  broken-link        a relative Markdown link to a file that is not there
  broken-projection  a pointer or link whose canonical skill is not there
  drifted-copy       a same-named copy that is neither identical nor a pointer
  size-over          a canonical skill passes SIZE_LIMIT for the first time
  size-growth        a canonical skill is GROWTH larger than its baseline
  description-size   a description is over DESCRIPTION_LIMIT; every session loads it
  unlinked-reference a file in references/ that SKILL.md never names, so no agent
                     knows to read it
  removal-account    an edit deletes lines; its message does not say what went
  eval-not-run       a skill with eval cases was edited; its message is silent on them

The last two hold an edit to Standard 03 requirement 10. They read wording, so
silence is not proof that an account is complete; a person judges that.
--message warns on any deleted line; --commits only when a skill lost lines
overall or had many replaced. Size is a prompt to look, not a reason to shorten.

Exit 0: checked (with or without findings). Exit 2: could not check, which is
never the same as healthy.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path, PurePosixPath

SIZE_LIMIT = 10_000   # bytes
GROWTH = 1.20
REWRITE_LINES = 10    # --commits reports a rewording only from this many lines
DESCRIPTION_LIMIT = 1_024   # characters; the agentskills.io maximum
POINTER_MAX = 3_000   # bytes; a longer same-named file is a copy, not a pointer

_LINK = re.compile(r"\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+[\"'][^)]*)?\)")
_PATHISH = re.compile(r"`([\w.@~-]+(?:/[\w.@-]+)+\.\w+)`")
_REMOVAL = re.compile(r"(?i)\b(remov\w*|delet\w*|dropp?\w*|moved?|cut|retired?|obsolete)\b")
_EVAL = re.compile(r"(?i)\beval")


class CannotCheck(Exception):
    pass


def git(*args: str, ok=(0,)) -> str:
    r = subprocess.run(["git", *args], capture_output=True)
    if r.returncode not in ok:
        raise CannotCheck(f"git {args[0]}: {r.stderr.decode('utf-8', 'replace').strip()}")
    return r.stdout.decode("utf-8", "replace")


def is_skill(path: str) -> bool:
    return PurePosixPath(path).name == "SKILL.md"


def finding(check: str, path: str, detail: str, **extra) -> dict:
    return {"check": check, "path": path, "detail": detail, **extra}


# --- text checks -----------------------------------------------------------

def read_frontmatter(text: str) -> tuple[dict[str, str], str | None]:
    """(keys, what is wrong). Keys are empty when the block cannot be read."""
    lines = text.lstrip("\ufeff").splitlines()
    if not lines or lines[0].strip() != "---":
        return {}, "no opening --- block"
    try:
        end = next(i for i, l in enumerate(lines[1:], 1) if l.strip() == "---")
    except StopIteration:
        return {}, "opening --- block is never closed"
    keys: dict[str, str] = {}
    block = lines[1:end]
    for i, line in enumerate(block):
        if not line.strip() or line[0] in " \t#-":
            continue
        m = re.match(r"([\w.-]+):(?:\s+(.*))?$", line)
        if not m:
            return {}, f"line {i + 2} is not 'key: value'"
        value = (m.group(2) or "").strip()
        if value and value[0] not in "\"'|>[{&*!" and re.search(r":\s", value):
            return {}, f"'{m.group(1)}' has an unquoted ': ', which YAML rejects"
        if not value or re.fullmatch(r"[|>][+-]?\d?", value):
            nested = []
            for l in block[i + 1:]:
                if l.strip() and l[0] not in " \t":
                    break
                nested.append(l.strip())
            value = " ".join(nested).strip()
        keys[m.group(1)] = value.strip("\"'")
    missing = [k for k in ("name", "description") if not keys.get(k)]
    return keys, f"missing {' and '.join(missing)}" if missing else None


def strip_code(text: str) -> str:
    text = re.sub(r"(?ms)^[ \t]*(```+|~~~+).*?^[ \t]*\1[ \t]*$", "", text)
    # An inline span may wrap onto the next line, but not past a blank one.
    return re.sub(r"(?s)(`+)(?:(?!\n\s*\n).)+?\1", "", text)


def missing_links(root: Path, path: str, text: str) -> list[str]:
    bad = []
    for target in _LINK.findall(strip_code(text)):
        if re.match(r"[a-zA-Z][\w+.-]*:|[#/]", target) or re.search(r"[{}$*<]|\.\.\.", target):
            continue
        rel = re.sub(r"%20", " ", target.split("#")[0].split("?")[0])
        full = Path(os.path.normpath(root / PurePosixPath(path).parent / rel))
        if full.is_relative_to(root) and not full.exists() and target not in bad:
            bad.append(target)
    return bad


# --- canonical skills and their projections --------------------------------

def projections(paths: list[str]) -> dict[str, str]:
    """{projection path: canonical path}, matched by folder name.

    Only <base>/skills/<name>/SKILL.md with a dot-folder base can be a
    projection. The canonical is skills/<name>/ if there is one, else
    .agents/skills/<name>/. Anything else stands on its own.
    """
    have = set(paths)
    out = {}
    for p in paths:
        parts = PurePosixPath(p).parts
        if len(parts) != 4 or parts[1] != "skills" or not parts[0].startswith("."):
            continue
        for base in ("skills", ".agents/skills"):
            canonical = f"{base}/{parts[2]}/SKILL.md"
            if canonical in have and canonical != p:
                out[p] = canonical
                break
    return out


def projection_problem(root: Path, path: str, text: str, canonical_text: str) -> tuple[str, str] | None:
    if text == canonical_text:
        return None
    if len(text.encode()) > POINTER_MAX:
        return "drifted-copy", "differs from the canonical skill and is too long to be a pointer"
    here = root / PurePosixPath(path).parent
    targets = [(here, t.split("#")[0]) for t in _LINK.findall(text) if not re.match(r"[a-z]+:|#", t)]
    # A path in backticks may be written from the repository root or from here.
    targets += [(base, t) for t in _PATHISH.findall(text) for base in (root, here)]
    targets = [(b, t) for b, t in targets if t.endswith(".md")]
    if not targets:
        return "drifted-copy", "differs from the canonical skill and names no file to load instead"
    if not any((b / t).exists() for b, t in targets):
        return "broken-projection", f"points at {targets[0][1]}, which is not there"
    return None


def size_problem(size: int, base: int | None) -> tuple[str, str] | None:
    if size > SIZE_LIMIT and (base is None or base <= SIZE_LIMIT):
        was = "new" if base is None else f"was {base}"
        return "size-over", f"{size} bytes, over {SIZE_LIMIT} for the first time ({was})"
    if base and size >= base * GROWTH:
        return "size-growth", f"{size} bytes, {round(100 * (size / base - 1))}% over its baseline of {base}"
    return None


def unlinked_references(path: str, text: str, tracked: list[str]) -> list[str]:
    """Files under this skill's references/ that SKILL.md does not name."""
    folder = f"{PurePosixPath(path).parent}/references/"
    return [p[len(folder):] for p in tracked
            if p.startswith(folder) and not re.search(
                rf"(?<![\w.-]){re.escape(PurePosixPath(p).name)}(?![\w-])", text)]


def check_tree(root: Path, mode: str, ref: str, baselines: dict | None) -> list[dict]:
    staged = mode == "staged"
    tracked, links, every = [], [], []
    for row in git("ls-files", "-s", "-z").split("\0"):
        info, _, path = row.partition("\t")
        if path and (staged or (root / path).exists()):
            every.append(path)
        if info.startswith("120000 "):
            if is_skill(path) or PurePosixPath(path).parent.name == "skills":
                links.append(path)      # an installed link, not a skill's own text
        elif path and is_skill(path):
            tracked.append(path)
    if staged:
        diff = ["diff", "--cached", "--name-only", "-z", "--diff-filter=ACMR"]
        touched = {p for p in git(*diff).split("\0") if p}
        gone = [p for p in git("diff", "--cached", "--name-only", "-z", "--no-renames",
                               "--diff-filter=D").split("\0") if p]
    elif mode == "changed":
        touched = {p for p in git("diff", "--name-only", "-z", "--diff-filter=ACMR",
                                  f"{ref}...HEAD").split("\0") if p}
        gone = [p for p in git("diff", "--name-only", "-z", "--no-renames", "--diff-filter=D",
                               f"{ref}...HEAD").split("\0") if p]
        ref = git("merge-base", ref, "HEAD").strip()
    else:
        touched, gone = None, []

    def read(path: str) -> bytes:
        if staged:
            r = subprocess.run(["git", "cat-file", "blob", f":{path}"], capture_output=True)
            if r.returncode:
                raise CannotCheck(f"cannot read staged {path}")
            return r.stdout
        try:
            return (root / path).read_bytes()
        except OSError as e:
            raise CannotCheck(f"cannot read {path}: {e.strerror}") from e

    def previous(path: str) -> int | None:
        rev = "HEAD" if staged else ref
        r = subprocess.run(["git", "cat-file", "-s", f"{rev}:{path}"], capture_output=True, text=True)
        return int(r.stdout) if r.returncode == 0 else None

    def baseline(path: str) -> int | None:
        if baselines is not None:
            return baselines.get(path)
        return None if touched is None else previous(path)

    # A tracked file missing from the working tree is an uncommitted deletion.
    if not staged:
        tracked = [p for p in tracked if (root / p).exists()]
    proj = projections(tracked)
    wanted = set(tracked)
    if touched is not None:
        # A deletion can break a skill that the commit did not touch.
        wanted = set(tracked) if gone else {p for p in tracked if p in touched or proj.get(p) in touched}

    out = []
    for path in links:
        if (touched is None or gone or path in touched) and os.path.islink(root / path):
            if bad := link_problem(root / path):
                out.append(finding("broken-projection", path, bad))
    for path in sorted(wanted):
        data = read(path)
        text = data.decode("utf-8", "replace")
        edited = touched is None or path in touched
        keys, why = read_frontmatter(text)
        if edited and why:
            out.append(finding("frontmatter", path, why))
        if path in proj:
            canonical = read(proj[path]).decode("utf-8", "replace")
            if bad := projection_problem(root, path, text, canonical):
                out.append(finding(bad[0], path, bad[1], canonical=proj[path]))
        else:
            for target in missing_links(root, path, text):
                out.append(finding("broken-link", path, target))
            for name in unlinked_references(path, text, every):
                out.append(finding("unlinked-reference", path, name))
            length = len(keys.get("description", ""))
            if edited and length > DESCRIPTION_LIMIT:
                out.append(finding("description-size", path,
                                   f"{length} characters, over {DESCRIPTION_LIMIT}; every session loads it"))
            if edited and (big := size_problem(len(data), baseline(path))):
                out.append(finding(big[0], path, big[1], size=len(data), baseline=baseline(path)))
    # A pointer left behind when its canonical skill is gone has no pair above.
    for path in sorted(wanted - set(proj)):
        parts = PurePosixPath(path).parts
        if len(parts) == 4 and parts[0].startswith(".") and parts[0] != ".agents":
            text = read(path).decode("utf-8", "replace")
            if len(text.encode()) <= POINTER_MAX and "canonical skill" in text.lower():
                for f in [f for f in out if f["path"] == path and f["check"] == "broken-link"]:
                    if is_skill(f["detail"]):
                        f.update(check="broken-projection",
                                 detail=f"points at {f['detail']}, which is not there")
    return out


# --- edits against their commit message ------------------------------------

def edit_findings(numstat: str, message: str, all_paths: set[str], lost_text_only=False, **extra) -> list[dict]:
    out = []
    proj = projections([p for p in all_paths if is_skill(p)])
    for line in numstat.splitlines():
        added, deleted, path = (line.split("\t", 2) + ["", ""])[:3]
        if not is_skill(path) or path in proj or path not in all_paths:
            continue
        folder = str(PurePosixPath(path).parent)
        gone, new = (int(n) if n.isdigit() else 0 for n in (deleted, added))
        # Afterwards, small rewordings are noise; at commit time they still warn.
        if lost_text_only and gone <= new and gone < REWRITE_LINES:
            gone = 0
        if gone and not _REMOVAL.search(message):
            out.append(finding("removal-account", path,
                               f"{gone} lines deleted or reworded; the message lists nothing removed", **extra))
        if any(p.startswith(f"{folder}/evals/") for p in all_paths) and not _EVAL.search(message):
            out.append(finding("eval-not-run", path,
                               "it has eval cases; the message does not say they ran or why not", **extra))
    return out


def check_message(message_file: str) -> list[dict]:
    try:
        raw = Path(message_file).read_text("utf-8", "replace")
    except OSError as e:
        raise CannotCheck(f"cannot read the commit message: {e.strerror}") from e
    message = "\n".join(l for l in raw.splitlines() if not l.startswith("#"))
    return edit_findings(git("diff", "--cached", "--numstat", "--no-renames"), message,
                         set(git("ls-files").splitlines()))


def check_commits(span: str) -> list[dict]:
    out = []
    revs = git("rev-list", "--no-merges", "--reverse", span, "--", "*SKILL.md").split()
    for rev in revs:
        out += edit_findings(
            git("show", "--numstat", "--no-renames", "--format=", rev),
            git("show", "-s", "--format=%B", rev),
            set(git("ls-tree", "-r", "--name-only", rev).splitlines()),
            lost_text_only=True, commit=rev[:12])
    return out


def link_problem(entry: Path) -> str | None:
    if not entry.exists():
        return f"links to {os.readlink(entry)}, which is not there"
    if entry.is_dir() and not (entry / "SKILL.md").is_file():
        return "links to a folder with no SKILL.md"
    return None


def check_surface(folder: str) -> list[dict]:
    root = Path(folder).expanduser()
    try:
        entries = sorted(root.iterdir())
    except OSError as e:
        raise CannotCheck(f"cannot read skills folder {folder}: {e.strerror}") from e
    out = []
    for entry in entries:
        if entry.is_symlink() and (bad := link_problem(entry)):
            out.append(finding("broken-projection", str(entry), bad))
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    mode = ap.add_mutually_exclusive_group()
    mode.add_argument("--staged", action="store_true")
    mode.add_argument("--changed-against", metavar="REF")
    mode.add_argument("--message", metavar="FILE")
    mode.add_argument("--commits", metavar="A..B")
    mode.add_argument("--surface", metavar="DIR", action="append")
    ap.add_argument("--baselines", metavar="FILE")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    try:
        if a.surface:
            found = [f for d in a.surface for f in check_surface(d)]
        else:
            root = Path(git("rev-parse", "--show-toplevel").strip())
            os.chdir(root)
            if a.message:
                found = check_message(a.message)
            elif a.commits:
                found = check_commits(a.commits)
            else:
                baselines = None
                if a.baselines:
                    try:
                        baselines = json.loads(Path(a.baselines).read_text())
                        assert isinstance(baselines, dict)
                        assert all(type(v) is int for v in baselines.values())
                    except (OSError, ValueError, AssertionError) as e:
                        raise CannotCheck(f"unusable baselines file {a.baselines}") from e
                m = "staged" if a.staged else "changed" if a.changed_against else "all"
                found = check_tree(root, m, a.changed_against or "", baselines)
    except CannotCheck as e:
        print(f"ERROR: skill health could not be checked: {e}", file=sys.stderr)
        return 2
    if a.json:
        json.dump(found, sys.stdout, indent=1)
        print()
    else:
        for f in found:
            where = f" (commit {f['commit']})" if "commit" in f else ""
            print(f"WARNING: {f['check']}: {f['path']}{where}: {f['detail']}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())

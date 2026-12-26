---
name: idea-capture
description: >-
  Keep a per-repo register of notional product ideas — ideas not yet decided,
  kept as food for future development instead of being forgotten, and kept out
  of the backlog. Captures napkin notes as structured idea entries (one per
  idea, duplicate-checked, with typed edges to related ideas and backlog
  items), promotes an idea to an ordinary backlog item, rejects an idea with a
  reason, and reads the register as a graph. Use when the operator says
  "capture this idea", "napkin note", "notional feature", "food for future
  development", "add to ideas", "park this idea", "not a backlog item yet",
  "promote IDEA-NNN to the backlog", "reject that idea", or "what's in the
  ideas register". Do not use for work that is already decided — that is a
  backlog item.
---

The backlog's undecided sibling: decided work goes in the backlog, ideas that
might be worth deciding one day go here. Nothing in the register is a
commitment. A sparse entry is fine.

Designation (Standard 03, requirement 4): **skill**. Splitting notes, judging
duplicates and proposing edges are judgment steps; there is no store verb to wrap.

## Rules

- **Where.** One file per repo, `.eposforge/ideas/ideas.md`. IDs are
  `<PREFIX>-IDEA-NNN`: `prefix` from `.eposforge/backlog/config.toml`, one above
  the highest in the file, never reused. Use the repo the operator names, else
  the current one, and say which before writing.
- **Do not create the file without a yes.** If it is missing, say so, offer to
  create it from the header below, and ask for the Area vocabulary (offer a
  draft) and the document **Serves** points at. If there is no backlog config,
  also ask for a prefix. Create only the ideas file, never a backlog.
- **Duplicates refine; they do not repeat.** Check every entry, including
  rejected and promoted ones, and the backlog files. If a note is substantially
  an existing idea, update that entry (new Source line, merged notes, same ID)
  even when the note adds a variation. If that entry was rejected, show the
  reason and ask whether anything has changed before reopening it.
- **One entry per distinct idea.** If part of a note is already decided work,
  say so instead of filing it.
- **Fill only what the note supports;** the rest is `TBD`. Do not invent
  requirements. No effort, priority, `Depends on:` or `Blocks:`.
  Area is never `TBD`: pick the closest value from the header's vocabulary.
  If a note is too vague for a story, still file it: keep the raw note in Notes
  and mark the Story as needing refinement.
- **Privacy.** Product ideas only: no account numbers, balances, names of
  private persons or other private facts. Point the Source line at raw material.
- **Entries are never deleted.** Rejected and promoted ones stop the same idea
  being rediscovered.
- **Report** what was written or refined, the edges added, and anything not filed.

## Edges

One per line, `- <type>: <TARGET-ID> — <short reason>`; the reason is expected
for `conflicts-with` and `alternative-to`. Targets are an ID in this file, a
backlog ID in this repo, or `<repo>:<ID>`. Use only these types:

| Type | Direction | Meaning |
|---|---|---|
| `depends-on` | directed | This idea needs the target to exist first. |
| `part-of` | directed | This idea is a component or refinement of the larger target idea. |
| `enables` | directed | This idea makes the target easier or possible (soft, not required). |
| `overlaps` | symmetric | Substantially the same ground; a merge candidate. Also used toward a backlog item that would serve this idea. |
| `conflicts-with` | symmetric | Assumptions or outcomes are in tension; give the reason. |
| `alternative-to` | symmetric | A different way to meet the same need; pick one. |
| `supersedes` | directed | This idea replaces the target (the target is usually then rejected). |
| `promoted-to` | directed | Written on promotion, pointing at the backlog item. |

- Symmetric edges go on both entries in the same edit. Directed edges go on the
  source only; never write an inverse. Never edit a backlog item to point back.
- Every target must exist. If one does not, report it instead of writing it. If
  it is in a repo you cannot read, call it unverified.
- Write the edges the note and the entries support, and report each one added.
  Ask first only for `supersedes`, because it usually leads to the target being
  rejected. (Changed 2026-12-26: asking about every edge had no recorded reason,
  and a wrong edge is visible in the report and easy to remove.)
- Changing an entry later means rechecking its edges.

## Entry template

```markdown
## <PREFIX>-IDEA-001: Short descriptive title (5–8 words)

**Story**
As a [user type], I want [capability] so that [outcome].

**Area**
<one value from this file's Area vocabulary; secondary in parentheses if relevant>

**Phase** (a guess, not a priority)
core | next | later | explore

**Status**
idea | refining | promoted → <BACKLOG-ID> | rejected — <one-line reason>

**Source**
<where it came from, e.g. "chat transcript: <topic>, <YYYY-MM-DD>">

**Serves**
<which goal in the repo's intent/vision it moves>

**Acceptance criteria** (optional until clearer)
- [ ] ... (or TBD)

**Notes / context**
...

**Open questions**
- ...

**Edges**
- depends-on: <PREFIX>-IDEA-003 — needs the canonical data model first
- part-of: <PREFIX>-IDEA-001
- conflicts-with: <PREFIX>-IDEA-009 — assumes a daily cadence; the workflow is monthly
- overlaps: <PREFIX>-011
```

Keep the field order and omit nothing; an empty field gets `TBD` (never Area),
or `- none yet` for Edges.

**Format rules — the file is machine-read.** Graph viewers that read
EposForge file backlogs can read this file too, so keep it strictly
parseable:

- Entry heading exactly `## <PREFIX>-IDEA-NNN: Title` — colon straight after
  the ID, one space.
- Each field label on its own line as `**Label**`, optionally followed by a
  parenthetical on the same line (`**Phase** (a guess, not a priority)`). The
  value runs on the following lines until the next `**Label**` line or the
  next `## ` heading.
- The Status value starts with `idea`, `refining`, `promoted` or `rejected`.
- Edges are list items `- <type>: <TARGET> — <reason>` (em dash, or ` - `,
  before the reason), or `- none yet`.
- Text before the first entry heading is the header, not an entry. The header
  uses no `## ` heading that matches the entry pattern.
- Fenced code blocks are ignored by readers, so templates and examples inside
  fences are never entries.

## File header template

A new `ideas.md` starts with this header. Fill the Area vocabulary with the
operator — it is repo-specific and it is the only list Area values may come
from.

```markdown
# Ideas register — <repo name>

Notional product ideas for this repo: not yet decided, kept as food for future
development. **This is not the backlog.** Nothing here has effort, priority or
a commitment. An idea becomes work only by promotion, which writes an ordinary
backlog item and marks the idea `promoted → <ID>`. Rejected and promoted
entries stay in this file.

- **ID prefix:** `<PREFIX>-IDEA-NNN` (from `.eposforge/backlog/config.toml`)
- **Area vocabulary:** `<area-one>` | `<area-two>` | `<area-three>` | `other`
- **Serves:** goals in `<path to this repo's intent or vision doc>`
- **Edge vocabulary:** depends-on, part-of, enables, overlaps (symmetric),
  conflicts-with (symmetric), alternative-to (symmetric), supersedes,
  promoted-to
- **Review:** with the slated backlog's re-evaluate dates, or when a new batch
  of ideas arrives.

Entries follow, newest at the end.

---
```

## Promote

1. The bar: a live decision is blocked on it, or there is measured, repeated
   pain. If the operator gave neither, ask before promoting.
2. Write an ordinary backlog item in that repo's format, citing the idea ID. On
   the file-based backlog, use
   `"${EPOSFORGE_HOME:?set EPOSFORGE_HOME}"/.eposforge/backlog/file-based-backlog/scripts/new-issue.sh`,
   then run the repo's backlog lint.
3. On the idea, set **Status** to `promoted → <BACKLOG-ID>` **and** add the edge
   `- promoted-to: <BACKLOG-ID>`.

## Reject

Needs a one-line reason; ask if none was given. Set **Status** to
`rejected — <reason>` and leave the entry and its edges. If another idea
replaces it, add `supersedes: <this ID>` there.

## Analyze

Read the edges as a graph. Report clusters (`part-of`, `overlaps`), prerequisite
chains, open `conflicts-with` and `alternative-to` choices without resolving
them, what a backlog item would unlock, and hygiene faults: missing targets,
one-sided symmetric edges, unknown types, written inverses. Change nothing
unless asked. Review with the slated backlog's re-evaluate dates or when a batch
of ideas arrives.

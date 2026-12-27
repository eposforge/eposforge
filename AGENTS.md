# Agent Instructions — EposForge

Shared instructions for AI coding assistants (GitHub Copilot, Claude Code,
and others) working in this repo. `.github/copilot-instructions.md`,
`CLAUDE.md`, and `GEMINI.md` are thin pointers to this file.

## How to talk in chat

Write for a human who has not read this repo. Use ordinary English.
Do not lead with backlog IDs or internal shorthand. If a tracked item
must be named, say what it is in words first, then the ID in parentheses.
Do not carry names from instruction files into chat unless the operator
used them first. IDs belong in files, commits, and review records — not
as the conversation vocabulary.

---

## What this repo is

EposForge is the specification and reference implementation of the
**dark-factory pattern** — a system where the operator declares capabilities
and AI agents build, deploy, and operate them. The repo is prose-first:
vision docs, architecture decision records, component contracts, and
research. It does carry code, but only in declared code roots
(`.eposforge/**/scripts` and `skills/*/scripts`) — once a procedure's steps
are known, the program lives there and a skill or runbook wraps it (see
Standard 15).

This repo has two layers that must stay explicit:

- **Spec layer**: `00-vision/`, `01-architecture/`, `02-roadmap/`, `03-research/`, `04-standards/`.
- **Self-host layer**: `.eposforge/` (the concrete adapter choices for this repo; uniform container name across framework and adopters).

---

## Agent coding guidelines

Behavioral ground rules for all agents working in this repo. Source of
truth: [04-standards/08-agent-coding-guidelines/agent-coding-guidelines.md](04-standards/08-agent-coding-guidelines/agent-coding-guidelines.md).
The bias is toward caution over speed; for trivial edits, use judgment.

1. **Think before coding.** State assumptions explicitly. If multiple
   interpretations exist, present them — don't pick silently. Push back
   when a simpler approach exists. If something is unclear, stop, name
   what's confusing, and ask.
2. **Simplicity first.** Minimum change that solves the problem. No
   features beyond what was asked, no abstractions for single-use content,
   no speculative configurability, no handling for impossible scenarios.
3. **Surgical changes.** Touch only what the task requires. Don't
   "improve" adjacent content, refactor what isn't broken, or remove
   pre-existing dead content — mention it instead. Remove only orphans
   your own change created. Every changed line should trace to the request.
4. **Goal-driven execution.** Restate the task as verifiable success
   criteria before starting — in this repo that means a named conformance
   command, lint script, or recall query, not "make it better". For graded/qualitative
   outcomes, success criteria MAY be expressed as a rubric. The scoring authority
   for a rubric must sit external to the implementing agent. For multi-step work,
   state a brief plan with a verify step per item, and loop until verified.
5. **Public/private boundary hygiene.** This public repo and all its docs, plans, standards, comments, and backlog items MUST NEVER name a specific adopter repository, its short identifier, or internal paths. Use only generic language ("the primary adopter", "an adopting repository", "the Adopter Platform Spec"). Specific names are leaks. Run the sensitive-literals check (and any adopter-name check) before proposing changes. When the task touches adoption, layout, or examples, first recall the boundary rules.
6. **Operator-facing language.** Chat in ordinary English. Do not lead
   with backlog IDs or internal shorthand. If a tracked item must be named,
   say what it is in words first, then the ID in parentheses. Do not carry
   names from instruction files into chat unless the operator used them
   first. IDs belong in files, commits, and review records — not as the
   conversation vocabulary.
7. **Options before building.** Before designing or building a new capability,
   search for something that already does it (this repo, existing MCP servers,
   open source), then compare two or three approaches that differ in kind,
   including adopting what exists. Recommend one; record the others and why
   they lost, and what was searched even if nothing was found, in the plan or
   decision record. Not for bug fixes, routine edits,
   or choices already settled.

---

## Declaring work done

Source of truth:
[04-standards/10-ungameable-gate/ungameable-gate.md](04-standards/10-ungameable-gate/ungameable-gate.md)
§Declaring Done When There Is No Gate. Done means the gate passed — never the
agent's own say-so. Where the gate exists, that rule already decides it. Where
it does not, these three apply:

- **A done claim carries its evidence.** Name the command, have run it in this
  task, show the result. No command behind it, no done claim — say what you did
  and call it a progress report.
- **No gate, no done.** If nothing runnable covers the behavior you changed,
  do not declare the task done. Say what you changed and what you could not
  verify. Writing the missing check is part of the task, not follow-up work.
- **A proxy is not the outcome.** A green lint, a clean build, a commit message
  naming the item, a container reporting healthy, a check only ever run on
  well-formed input, a test written from the code instead of the spec, or your
  own re-read of your own diff — none of these is evidence the work is done.
  They pass while the outcome fails; that is the whole failure mode.

---

## Active execution plan (instance)

When executing backlog items for the in-flight **inference cost-control +
knowledge-tree migration** (`EF-015` onward), first load the detailed execution
plan at `.scratchpad/execution-plan.md` and the strategic context in
`.scratchpad/high-level-plan.md` (both local / gitignored on this instance). They
carry the execution order, the **inference-cost gate** (do not run a bulk
re-cognify before the credit-funded inference gateway is live and budget-capped),
cross-repo host-stack coordination, and the migration design source
`.scratchpad/knowledge-tree.txt`.

---

## Standards

Terms such as Component, Adapter, Product, Deliverable, Living Spec, Migration,
the Phase ladders and the relationship names are defined in
`00-vision/01-ontology.ttl`. Look a term up there before using it in a document.
Three are easy to get wrong:

- **Living Spec** attaches to a **Product**, one current spec per product, even
  when the product spans several repos. It does not attach to a repo or a
  **Deliverable** (a shippable output).
- **Spec Graph** is the queryable projection of Living Specs. **Working Memory**
  is the shared replacement for each tool's native memory. They are not the same.
- **Component** is an architectural slot; **Adapter** is what fills it. The
  roster is the [Component Catalog](01-architecture/02-components/README.md).

- Ontology + Taxonomy: `00-vision/01-ontology.ttl` is the source combining the domain ontology (dark factory pattern in OWL) and knowledge taxonomy (SKOS + ef:kind for the canonical tree). Editorial workflow is governed by the maintain-ontology skill (and evolving 04-standards policy).
- MCP-first and canonical source policy: `04-standards/05-canonical-doc-sources/` and `04-standards/04-mcp/`
- Agent skills: creating them (skill vs tool vs runbook vs prompt pack), editing them or this file (requirement 10), and what may load at session start (requirement 11): `04-standards/03-agent-skills/agent-skills.md`
- Naming and documentation hygiene: `04-standards/01-naming-conventions/naming-conventions.md`
- Refactoring discipline for mirrored research paths: `04-standards/06-research-mirror/research-mirror.md`
- Session chairs (judgment seats vs skills vs tools vs component roles): `04-standards/14-session-chairs/session-chairs.md`
- Cross-agent review (three-payload loop, mechanical stop rule, diff-score bracketing, strangler-fig migration visibility, model-vendor diversity, transport clearance): `04-standards/16-cross-agent-review/cross-agent-review.md`
- Product datastore draft (open catalog, not a standard): `docs/product-datastore-draft.md`. Stores named there have been examined. They are not the allowed set.

---

## Files and structure

```
00-vision/          Principles, glossary, north star
01-architecture/    Component contracts, adapter pattern, pattern ADRs
02-roadmap/         Phase plans
03-research/        Domain research including spec-graph integration notes
.eposforge/           Self-host implementation for this repo (uniform container)
.eposforge/spec-graph/graphrag/  GraphRAG project (settings, prompts, output/)
.eposforge/spec-graph/cognee/    Cognee ontology-grounded extraction adapter
.eposforge/spec-graph/cognee/scripts/   Cognee adapter scripts
.eposforge/spec-graph/graphrag/scripts/ GraphRAG adapter scripts (rebuild.sh, index.sh, import.sh)
.eposforge/spec-graph/scripts/hooks/    Spec-graph hook fragments composed into .git/hooks/
.eposforge/source-control-ci/github-and-actions/scripts/ SCM/CI checks, hook composer, hook fragments
.eposforge/SPEC.md    Living Spec for this repo's Spec Graph adapter
```

Paired-change rule: changes to the specific files enumerated in the
`.eposforge/SPEC.md §Paired-change rule` section must update `.eposforge/SPEC.md`
in the same commit. Additions to `.eposforge/spec-graph/` that
are not in that list do not require an `.eposforge/SPEC.md` update.

---

## Agent Workflows

**`/modifyef`** — when the operator describes additions, deletions or edits to
the EposForge architecture, follow
[docs/runbooks/modify-architecture.md](docs/runbooks/modify-architecture.md):
reconcile with the graph, clarify, implement with the exact ontology keywords,
then offer the graph update.

---

## Conventions

Conventions are standardized under `04-standards/`.

- Naming and doc hygiene: `04-standards/01-naming-conventions/naming-conventions.md`
- Research path refactor discipline: `04-standards/06-research-mirror/research-mirror.md`

Operational conventions retained here:

- Do not commit `.eposforge/spec-graph/graphrag/output/`, `.eposforge/spec-graph/graphrag/cache/`, `.eposforge/spec-graph/graphrag/.venv/`, `.eposforge/spec-graph/cognee/.venv/`, `.eposforge/spec-graph/cognee/.cognee/`,
  `.env`, or any file containing API keys or passwords.
- Never edit generated output under `.eposforge/spec-graph/graphrag/output/`.
- **Adapter script placement (enforced).** All scripts owned by an installed
  adapter — hooks, runners, helpers — live under
  `.eposforge/<component>/scripts/` (or
  `.eposforge/<component>/<adapter>/scripts/` when a component has
  multiple adapters). The flat `.eposforge/scripts/` directory is not permitted.
  The check at
  `.eposforge/source-control-ci/github-and-actions/scripts/check-installed-scripts-layout.sh`
  enforces this from the `pre-commit` hook and the
  `installed-scripts-layout` GitHub Actions workflow; both fail any commit
  that puts files under `.eposforge/scripts/`.
- **Git hooks are component-owned and composed.** Each installed adapter that
  needs git-hook behaviour places a fragment at
  `.eposforge/<component>/scripts/hooks/<git-hook-name>` (or
  `<component>/<adapter>/scripts/hooks/<git-hook-name>`). The composer at
  `.eposforge/source-control-ci/github-and-actions/scripts/install-hooks.sh`
  discovers all fragments and writes a dispatcher into `.git/hooks/<name>`
  that runs every fragment in order. Developers run the composer once per
  clone, per host; it is portable between srv-docker-hp (native bash) and
  ws-dev-1 (Git Bash).
- Scratchpad: write all temporary files — plans, scratch notes, ad-hoc test
  artifacts, logs, proto-test data, diff outputs — under `.scratchpad/` (repo
  root). This directory is gitignored. Never write temp files (for example
  `diff*.txt`) to the repo root or any tracked path. (`scratchpad/` without the
  dot remains gitignored as a legacy alias.)
- Skills placement: store canonical skill content under `skills/<name>/`.
  Keep `.github/skills/<name>/SKILL.md` as a thin wrapper that points to the
  canonical location. Create-side contract (including when the artifact
  must be a Tool Transport tool instead of a skill):
  `04-standards/03-agent-skills/agent-skills.md`.
- **Technical findings go in the repo, not personal memory.** When you discover
  vendor bugs, version-specific behavior, API quirks, or diagnostic recipes for
  a system this repo integrates with (Cognee, Anthropic SDK, Kuzu, etc.),
  document them in the relevant adapter doc under
  `.eposforge/<component>/<adapter>/` (e.g. `cognee/cognee.md`).
  Operational and access setup belongs in the relevant repo skill. Personal
  memory is for pointers to where the canonical info lives, not for the info
  itself.
- **Pull before editing source-of-truth files.** This repo is developed from
  multiple hosts (srv-docker-hp and ws-dev-1). Before editing a shared
  source-of-truth file (e.g. `00-vision/01-ontology.ttl`), run
  `git fetch && git log HEAD..origin/<branch> --oneline` and pull if upstream
  commits exist. Prefer `git pull --ff-only` when local uncommitted work is
  absent. Don't trust `git status`'s "up to date with origin" without a fresh
  fetch first.

## Backlog management

- Backlog load rules:
  - Load `.eposforge/backlog/backlog.md` during active fix work (open,
    in-progress, blocked only).
  - Load `.eposforge/backlog/backlog-slated.md` during planning and deferral
    decisions.
  - Load `.eposforge/backlog/backlog-archive-index.md` first for regression checks;
    open `.eposforge/backlog/backlog-archive.md` only for full historical detail.
- Cross-repo planning: when multiple working directories are present,
  run `bash "${EPOSFORGE_HOME:?set EPOSFORGE_HOME}"/.eposforge/backlog/file-based-backlog/scripts/aggregate.sh --plan`
  before planning the next iteration.
- Operator commands (each anchored via `EPOSFORGE_HOME`,
  `.eposforge/backlog/file-based-backlog/scripts/<name>`):
  - `new-issue.sh`
  - `lint-backlog.sh`
  - `sweep-resolved.sh`
  - `aggregate.sh --plan`
  - `aggregate.sh --regressions <keyword>`
  - `aggregate.sh --graph`
  - `aggregate.sh --strangler`
- Migration debt visibility (EF-066): an item carrying `LegacyShapeOf: <slug>`
  means this shape is being strangled toward `<slug>` — do not invest further
  here; check `aggregate.sh --strangler` for the migration's target shape before
  building on a legacy-flagged item. `Migration:`/`LegacyShapeOf:`/
  `TargetShapeOf:` are associative fields (`docs/schema.md`), not
  `Depends on:`/`Blocks:`.
- Named migration `procedure-skills-to-programs` (EF-086/EF-087): a step-list
  procedure skill or a cwd-relative invocation is the legacy shape — do not
  invest, wrap a program instead. Skills carrying `legacy_shape_of:
  procedure-skills-to-programs` in frontmatter are marked instances of this.
- Program-first procedures (Standard 15, EF-088): call a procedure's program
  via its documented home variable, never cwd-relative; name a `vehicle-class:`
  before committing any new program ("default" and "quicker" are not valid
  reasons); Living Specs declare `operating_inference` where it applies.

---

## Updating the knowledge graph

The steps live in `skills/update-spec-graph/SKILL.md`. Load it first. The rules
that stop the wrong path:

- **Asked to update or rebuild the graph, or the ontology changed:** the graph
  must be wiped, then rebuilt. Never run `bulk-rebuild.sh` or an incremental
  sync on the existing graph instead: old nodes stay and a changed ontology
  does not attach.
- **Authority to wipe is separate from needing one.** If the operator asked to
  update or rebuild the graph, say you will wipe and rebuild, and wait; a yes
  authorizes it. If they did not ask, including when an ontology edit is what
  makes the wipe necessary, it needs the exact phrase
  **"I authorize KG wipe"**. A Ladybug version-code error is not a reason to wipe.
- **Only documents changed and `00-vision/01-ontology.ttl` did not:** incremental
  sync. Never pass the ontology file to `--added` or `--modified`.
- `completion=0` in `cognee-sync` output is expected; it counts only embedding
  prompt tokens.
- GraphRAG is a legacy fallback, not the active adapter. Its commands are in
  `docs/runbooks/modify-architecture.md`.

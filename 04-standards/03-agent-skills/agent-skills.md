---
doc_kind: standard
scope: eposforge-pattern
maturity: adopted
source_of_truth: yes
---

# Agent Skills

## Status

- adopted: 2026-08-19
- supersedes: none
- declined-options:
  - "treat a skill as the way to expose a system-of-record verb" —
    declined; that is a [Tool Transport] capability (normally an MCP
    tool). A skill may wrap tools with chair, order, dry-run, or a
    human gate. It MUST NOT be the only agent surface for a store
    verb.
  - "collapse skills into session chairs" — declined; see
    [session-chairs](../14-session-chairs/session-chairs.md).
  - "require every skill to declare Adapter metadata" — declined;
    metadata is optional except when a product skill touches a future
    Adapter.
- spec-version: n/a

## Scope

This standard is the create-and-edit contract for agent skills in
EposForge and in adopting repositories. It governs when to mint a skill,
how the files are laid out, how skills relate to tools, runbooks, and
prompt packs, and how an existing skill is edited. Requirement 10 also
covers agent instruction files (`AGENTS.md`, `CLAUDE.md`).

It does not govern install/projection onto CLI surfaces (that is the
consume-side contract: `skills/INSTALL.md` and EF-032 / EF-063). It
does not govern session chairs. It does not govern Tool Transport
protocol or server assignment.

## Normative requirements

1. **Layout.** A skill is a directory `skills/<name>/` whose required
   file is `SKILL.md`. Frontmatter MUST include `name` and
   `description`. The layout MUST be compatible with
   [agentskills.io](https://agentskills.io). Optional `scripts/` and
   `references/` live beside `SKILL.md`. The directory name and
   `name` field MUST be lowercase-hyphenated.

2. **Canonical store vs wrappers.** Canonical skill content MUST live
   under the owning repository's `skills/<name>/`.
   `.github/skills/<name>/SKILL.md` MUST be a thin wrapper that points
   at the canonical `SKILL.md` (and any needed references). Per-CLI
   copies are pointers or install projections, not forks.

3. **Content SoT is not auto-discovery.** Bare `skills/` is the
   content source of truth. A coding CLI MUST NOT be assumed to load
   that tree. Consume/install is a separate step
   (`skills/INSTALL.md`, EF-032, EF-063).

4. **Designation: skill vs tool vs runbook vs prompt pack.** Before
   creating a skill, apply this test. Exactly one designation wins.

   | Artifact | Essential characteristic | Mint when |
   |---|---|---|
   | **Tool** | A named function the runtime registers (schema, description, operator toggle). A verb on a system of record. | The body would be "call this API/CLI against a store" with structured inputs and outputs and no human gate in the middle. |
   | **Skill** | A discoverable procedure a [session chair](../14-session-chairs/session-chairs.md) may invoke. | Order, refusals, dry-run, or a human gate over one or more tools; or a repeatable recipe that is not a store verb. |
   | **Runbook** | Operator-facing procedure, usually invoked by a human or by an operator-chair session. | The audience is the operator restoring or operating infrastructure, not a Dev Product discovering a slash command. |
   | **Prompt pack** | One-off or local prompt text that is not versioned as a factory skill. | Personal or throwaway; MUST NOT be the SoT for a shared factory procedure. |

   A skill whose body is only a store verb (flags, URL, exit codes)
   is **non-conformant** unless those steps invoke an existing
   [Tool Transport] tool and the skill adds chair, order, dry-run, or
   a human gate. File a Tool Transport item instead of, or as well as,
   the skill.

   Platform/substrate lifecycle (host compose, elevation prompts,
   secret *set* that must not enter a transcript) MAY remain a skill
   or runbook. That exception is for human gates and host mutation,
   not for product or factory stores.

5. **Thin wrapper over tools.** When a skill ships helper scripts,
   the scripts are ordinary executables. They are not tools until a
   Tool Transport adapter registers them. The skill MUST tell the
   chair which tool or script to call; it MUST NOT imply that
   `scripts/` appears in a Dev Product tool picker.

6. **Adapter metadata (optional).** A product skill that touches a
   future Adapter SHOULD declare the Adapter fields from
   [the adapter pattern](../../01-architecture/00-adapter-pattern/adapter-pattern.md)
   that it already knows (`component`, `privacy_posture` when
   relevant). Every such skill MUST include a section titled
   `## Eposforge non-conformances` listing contract gaps (missing
   slot, unofficial invocation surface, policy not yet enforced).
   Skills that do not touch an Adapter omit both.

7. **Create checklist.** An agent that mints a skill MUST:

   1. Run the designation test in requirement 4 and record the
      winner. If the winner is **tool**, stop and file Tool
      Transport work.
   2. Write `skills/<name>/SKILL.md` with `name` and `description`
      (description MUST state trigger phrases).
   3. Add a thin `.github/skills/<name>/SKILL.md` wrapper when the
      repository uses GitHub skill discovery.
   4. Note consume/install projection (`skills/INSTALL.md` or the
      adopter overlay). Do not assume `skills/` auto-loads.
   5. Add `## Eposforge non-conformances` when requirement 6
      applies.

8. **Consume checklist.** An agent that installs or tells an operator
   how to use a skill MUST:

   1. Treat `skills/<name>/` as content SoT, not as "the CLI has
      this skill."
   2. Use `skills/INSTALL.md` / `skills/install.sh` (EF-032) and the
      fleet surfaces in EF-063 rather than hand-copying trees.
   3. Leave Tool Transport assignment (which MCP servers a CLI
      loads) to the MCP assignment plane (EF-080). Installing a
      skill does not register a tool.
   4. Treat an installed script-calling skill as **not installed**
      when its documented home variable is unset and the skill
      cannot otherwise resolve the clone it wraps
      (`skills/INSTALL.md`).

9. **Program-first wrapping.** When the designation test in requirement 4
   picks **skill** or **runbook** and the procedure's steps are known, the
   skill or runbook MUST name the program that holds those steps and
   invoke it via that program's documented home variable — never a
   cwd-relative path. The skill body is then when / dry-run / gate /
   verify; it MUST NOT be the only place the steps exist. Platform or
   substrate lifecycle with a human gate (setting a secret, an elevation
   prompt, applying a compose change) MAY remain a skill wrapping a
   program that a human runs — the exception is the human gate, not
   "the steps are cheaper to keep in prose." Judgment skills (elicitation,
   prompt refinement, the portfolio-review judgment steps) stay skills,
   as prose. Where a judgment skill has a mechanical half, that half is a
   program: the docs-lint pair — a deterministic link checker as the
   floor, the skill carrying the semantic half — is the model. See
   [program-first-procedures](../15-program-first-procedures/program-first-procedures.md)
   for the vehicle-class table, the home-variable invocation contract,
   and gates G1-G4 that enforce this requirement mechanically.

10. **Editing a skill or instruction file.** Rewriting from general
    knowledge keeps what a model already knows and loses what it does not:
    operator corrections, local facts, and exceptions. An agent that edits
    one MUST:

    1. State in the commit message the failure, decision, or changed fact
       that prompted the edit. "Tidy" or "improve" alone is not a reason.
    2. Change only what that reason needs. A wholesale rewrite or
       shortening needs the operator's request or approval.
    3. List in the commit message every rule, exception, or fact the edit
       removes, and where it now lives or why it is obsolete. Compare old
       and new line by line; do not list from memory. Rewording that
       weakens a MUST or drops a condition counts as removal.
    4. Rerun the skill's eval cases, if it has any, on the text being
       committed. If they cannot be run, say so in the commit message.

    Text about safety, privacy, secrets, or destructive actions is not
    removed because a test shows no difference without it.

11. **Progressive disclosure.** Agent context is loaded in stages, and
    each stage costs every session or run that reaches it. Put text in
    the latest stage that still works:

    | Stage | Loaded | Holds | Limit |
    |---|---|---|---|
    | Instruction file | Every session | Only what every session needs and an agent could not find by itself | Set one per file; warn over it |
    | Skill `description` | Every session, for every installed skill | What the skill does and its trigger phrases | 1,024 characters (the agentskills.io maximum); aim for 600 |
    | `SKILL.md` body | When the skill is used | What every run needs: rules, order, gates, and which file to read at which step | 10,000 bytes; over it, split or record why not |
    | `references/`, `scripts/` | When a step needs it | Detail that one step or branch needs | None |

    1. `SKILL.md` MUST name every file in `references/` and say when to
       read it. An unnamed file is never read.
    2. A split MUST move text word for word. Rewording is a separate
       edit under requirement 10.
    3. A safety, privacy, or approval rule that applies before a step is
       reached MUST stay in `SKILL.md`.
    4. Two instruction files that load in the same session MUST NOT
       repeat each other. When a file for other tools repeats one that
       is already loaded, name the sections still worth reading.
    5. Install a skill only on surfaces where it is used, and turn off
       vendor-supplied skills nobody uses. A CLI may cap the skill
       list; past the cap, unused skills push out the descriptions of
       used ones.
    6. An adopter MUST measure what a real session loads before any work
       starts, in tokens, against a limit it set, and MUST report a
       session start that passes the limit. File sizes alone miss tools
       and skills the vendor adds. MCP servers are part of that total:
       see [mcp-first routing](../04-mcp/README.md) requirement 9.

## Conformance

- Verify the standard is listed:
  `rg "03-agent-skills" 04-standards/README.md AGENTS.md`
- Verify section order and frontmatter against
  [standards-meta](../00-standards-meta/standards-meta.md).
- Verify the designation table names tool, skill, runbook, and
  prompt pack:
  `rg -n "skill vs tool|Designation: skill vs tool" 04-standards/03-agent-skills/agent-skills.md`
- Verify a thin wrapper exists for at least one shipped framework
  skill:
  `rg -l "Thin wrapper" .github/skills/*/SKILL.md`
- Recall probe after ingest: "where do skills live" / "skill vs
  runbook" / "skill vs tool" MUST name this standard and MUST say a
  store verb is a [Tool Transport] tool.
- Verify the program-first wrapping requirement is stated:
  `rg -n "Program-first wrapping" 04-standards/03-agent-skills/agent-skills.md`
- Verify the editing requirement is stated:
  `rg -n "Editing a skill or instruction file" 04-standards/03-agent-skills/agent-skills.md`
- Instruction-file size (warning only):
  `.eposforge/source-control-ci/github-and-actions/scripts/check-instruction-size.sh`
- Skill health: links, copies, size, description length, unnamed
  reference files, and requirement 10's commit-message account (warning
  only):
  `.eposforge/source-control-ci/github-and-actions/scripts/check-skill-health.py`
- Verify the staged-loading requirement is stated:
  `rg -n "Progressive disclosure" 04-standards/03-agent-skills/agent-skills.md`
- Recall probe after ingest: "how much context should a skill load at
  session start" MUST name this standard and the four stages.
- Verify `skills/INSTALL.md` states the unset-home-variable rule:
  `rg -n "not installed" skills/INSTALL.md`

## Related

- [session-chairs](../14-session-chairs/session-chairs.md) — chairs
  invoke skills; they are not skills.
- [mcp-first routing](../04-mcp/README.md) — consume existing MCP;
  expose factory SoR verbs as tools.
- [Tool Transport] — where tools live.
- [adapter-pattern](../../01-architecture/00-adapter-pattern/adapter-pattern.md) —
  `invocation_surface` may be MCP or a skill; the designation test
  chooses.
- [program-first-procedures](../15-program-first-procedures/program-first-procedures.md) —
  the program-first wrapping contract requirement 9 feeds into: vehicle
  classification, the home-variable invocation contract, gates G1-G4.
- Consume-side: `skills/INSTALL.md`, EF-032, EF-063.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Tool Transport]: ../../01-architecture/02-components/tool-transport.md

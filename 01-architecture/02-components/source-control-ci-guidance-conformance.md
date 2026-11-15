---
doc_kind: architecture-contract
scope: eposforge-pattern
maturity: draft
source_of_truth: yes
---

# Guidance conformance (named sub-contract of Source Control + CI)

This is **not a component slot**. It is a named sub-contract owned by
[Source Control + CI], beside the
[test runner](./source-control-ci-test-runner.md). The test runner proves a
repository's own standing properties. This sub-contract checks a repository
against the **guidance** it inherits: the standards, architecture rules and
conventions written in guidance repositories, which agents are expected to
follow.

## Purpose

Most guidance is written as prose, and its conformance is "review in pull
request". An agent that never thinks of a rule never tests it. A cross-agent
reviewer only sees the claims the implementer chose to record.

Some guidance can never be fully scripted, because the rule asks what a file
is about. An example: "a file is reusable if every adopter would take it as it
is, and adopter-owned if each adopter would write their own". This sub-contract
splits every such rule into two parts:

1. **A label an author declares**, with a reason. For example,
   `content_layer: reusable, because an adopter takes it unchanged`.
2. **Everything that follows from the labels.** For example: reusable files
   never name an implementing repository, and never link to an adopter-owned
   file.

Part 2 is a question about the shape of a graph. It is answered exactly when
the graph is built only from declared labels and parsed links. Part 1 stays a
judgment: the reviewer checks one thing for each changed file, which is whether
its declared label is true to its content.

**Verdicts come only from the declared graph.** An LLM-extracted spec graph may
give a reviewer context. It never decides pass or fail, because its labels are
model output that nobody reviewed.

## Contract

Any Adapter that fills this sub-contract MUST:

1. **Build a declared graph.** Every node and edge comes from something an
   author wrote: declared labels (front matter or an equivalent marker the
   vocabulary names), Markdown links and relative paths, slot or symbol tokens
   the vocabulary defines, binding manifests, and the guidance files below.
   No LLM takes part in building it.
2. **Keep undecidable nodes.** A file whose labels are missing or unparseable
   is a node marked `undeclared`. A link that resolves to nothing is marked
   `unresolved`. Neither is dropped, because dropping it would make every
   query about it pass by omission.
3. **Read three guidance files.**
   - `vocabulary.toml` in each guidance repository: the labels it defines,
     their allowed values, and which files must carry them. Each graph keeps
     its own vocabulary, and nobody else's terms are imported.
   - `rules.toml` in each guidance repository: one entry per normative
     requirement, citing the requirement's source.
   - `guidance.toml` in each target repository: the guidance repositories it
     inherits, and any `waives` entries, each with a reason.
4. **Treat rules as data.** A rule is either `kind = "query"` in a fixed set of
   shapes, or `kind = "judgment"`. Guidance repositories ship no code to the
   runner. A target's rules are evaluated only over the target's own graph, so
   one repository's rules never run code in, or reach into, another's.
5. **Support at least these query shapes:** `require label`, `forbid edge`
   (optionally to matching nodes), `require edge`, `forbid node` matching a
   property outside a path, and `unique`. A rule that needs more is written as
   `judgment` until a shape is added to this contract. It never escapes to code.
6. **Give judgment rules signals.** A judgment rule may name queries whose hits
   are shown to the reviewer as things to look at. A signal never fails a
   change. A signal whose correct fix depends on judgment carries
   `fix_hint = "flag-only"`.
7. **Read from commits, never the working tree.** Build the graph at the base
   and head revisions.
8. **Use one rule set for both revisions: the head's.** This covers
   `rules.toml`, `vocabulary.toml` and `guidance.toml` from every inherited
   guidance repository, at the revision the head names.
9. **Evaluate what changed, and re-evaluate when rules change.** Normally,
   evaluate the nodes that changed and the nodes whose edges changed. When a
   rule, vocabulary or guidance file changed, evaluate every node the changed
   rules apply to. Node identity is the repository path. A rename found by the
   version-control system maps the base path to the head path.
10. **Return exactly one result per rule and node:**

    | Result | Meaning | Effect |
    |---|---|---|
    | `pass` | the query holds | none |
    | `fail` | the node is new in the change, or passed on base and violates on head | blocks |
    | `fail-existing` | the node exists on base and its base content already violates head's rules | reported, does not block |
    | `cannot-tell` | a node the rule needs is `undeclared` or `unresolved` | blocks, except as allowed by requirement 12 |
    | `judgment` | a judgment rule applies; signals attached | goes to the reviewer |

    This holds on the very change that adds or tightens a rule. A violating
    file added alongside a new rule is `fail`, not `fail-existing`.
11. **Measure rule coverage.** For each guidance repository, count its
    normative requirements, using a marker its vocabulary declares, and the
    `rules.toml` entries citing them. A requirement with no entry is `unruled`.
    The unruled count is a floor that may only go down.
12. **Bootstrap by labelling on touch.** In a repository that newly inherits a
    vocabulary, a changed file must carry its required labels from the first
    run, and `cannot-tell` on a changed file blocks. Until that repository's
    `undeclared` count reaches zero, `cannot-tell` on an untouched file is
    reported, not blocking. That floor prevents regression. It does not finish
    the labelling, so the labelling pass MUST be scheduled as tracked work when
    the repository opts in. Every report for the repository leads with its
    `undeclared` count. Labels are judgments: a labelling pass is reviewed, and
    the adopter confirms the costly ones. An LLM never writes labels unreviewed,
    because that would rebuild the extracted graph under a new name.
13. **Run standalone.** The checker is one command. The cross-agent review, the
    test runner's suite and push CI are all callers. A check that runs only
    inside one agent's review hook misses every other agent's work.
14. **Hand results to the cross-agent review as harness-authored claims.** The
    implementer cannot add, edit or drop them. A `fail` stops the review before
    a reviewer is selected. Each `judgment` result reaches the reviewer as a
    checklist item. The item carries the rule, the declared label with its
    reason, and the signals. The reviewer answers each item with
    `label-holds`, `label-wrong` or `cannot-see`. `cannot-see`, recorded when
    clearance withheld the deciding content, is never counted as a pass.
15. **Treat the built graph as carrying the highest clearance of its sources.**
    Paths and labels of adopter-owned files can themselves be private. A built
    graph is never committed to a public tree.

## Required Adapter metadata

In addition to the universal fields in
[the Adapter Pattern](../00-adapter-pattern/adapter-pattern.md) and the
[Source Control + CI] fields:

- `conformance_command` — the one command that evaluates a target repository
  between two revisions.
- `query_shapes` — the shapes supported, at least the five in requirement 5.
- `guidance_files` — where the adapter reads `vocabulary.toml`, `rules.toml`
  and `guidance.toml`. Default: `.eposforge/guidance/`.
- `example_not_mandate` — `true` for any reference implementation published
  from this repository.

## Boundaries

- **Is:** the gate that turns written guidance into checks the implementer
  does not choose.
- **Is not:** a new component. Do not add it to the component roster.
- **Is not:** the judgment itself. Whether a declared label is true stays with
  the reviewer, and with the adopter for costly calls.
- **Is not:** an LLM-extracted spec graph, and does not replace one. Verdicts
  never come from extracted labels.
- **Is not:** a shared ontology. Each guidance repository owns its vocabulary.
  Graph exports use the adopter's interchange columns and keep `content_layer`
  (or any vocabulary label) apart from any graph-of-origin column.
- **Is not:** code-structure checking. A deterministic code graph may
  contribute edges later.
- **Is not:** a mandate of SHACL, Rego, a graph database, or any other named
  vendor. SHACL over an RDF export is a natural upgrade path if the query
  shapes run out.

## Reference implementations

None yet. The primary adopter's host design is the first worked instance.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Source Control + CI]: ./source-control-ci.md

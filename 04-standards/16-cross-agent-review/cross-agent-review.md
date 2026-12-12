---
doc_kind: standard
scope: eposforge-pattern
maturity: adopted
source_of_truth: yes
---

# Cross-Agent Review

## Status

- adopted: 2026-12-12
- supersedes: none
- declined-options:
  - "add a new component slot for cross-agent review" — declined; cross-agent
    review is a protocol across existing slots ([Dev Product] in the
    `implementer` and `reviewer` session chairs, selected under [Orchestrator]
    and [Agent Policy]), not a factory component slot.
  - "reconstruct the review handoff at the end of the session" — declined;
    end-of-session summaries drop discovered traps and unverified claims after
    context compaction. Claims must be appended while evidence is live.
  - "terminate the review loop when the reviewer emits a positive verdict" —
    declined; termination must be decidable from closed-vocabulary fields and
    pre-run mechanical checks, never from either agent's prose opinion.
  - "two-payload exchange (handoff and findings only)" — declined; without a
    disposition leg, round N+1 re-asserts instead of answering findings and
    cannot converge deterministically.
  - "trigger a review on every changed line, or leave review triggering solely
    to agent self-declaration" — declined; triggering on trivial edits wastes
    budget, while pure self-declaration lets large changes opt out. In an
    installed review harness, agent declaration must be bracketed by a computed
    diff score where the score wins above the ceiling.
- related: Standard 08 (agent coding guidelines), Standard 10 (ungameable gate),
  Standard 14 (session chairs), Standard 15 (program-first procedures)
- spec-version: 1 (`eposforge.crosscheck.{handoff,findings,disposition}/1`)

## Scope

This standard defines the cross-agent review contract ("crosscheck"): how work
produced by one [Dev Product] sitting in the `implementer` session chair is
verified across bounded rounds by a distinct, cold-spawned [Dev Product]
sitting in the `reviewer` session chair.

It governs:

1. The three-payload round contract and mechanical stop rule.
2. Work-size declaration, diff-score bracketing, up-front operator consent, and
   in-repository plan placement.
3. Strangler-fig migration visibility during authoring and review.
4. Finalization order, vendor-diverse reviewer selection, transport clearance
   recomputation, and inbound command execution guards.

It does not replace the standing [Test runner](../../01-architecture/02-components/source-control-ci-test-runner.md) under [Source Control + CI] or
the durable merge gate in [ungameable-gate](../10-ungameable-gate/ungameable-gate.md):
standing properties live in the repository tree and run with no review payload,
whereas review claims are change-time assertions that frequently graduate into
standing checks. Which specific vendor agents are installed and what clearance
tier each repository carries remain adopter routing policy under [Agent Policy].

### Two-layer implementation boundary

Fulfillment of this standard splits across two layers so portable payload
arithmetic stays vendor-neutral while policy and harness wiring bind in each
adopting instance:

1. **Portable contract layer (`.eposforge/crosscheck-schemas/`):** ships the
   three versioned JSON Schemas (`handoff.v1.json`, `findings.v1.json`,
   `disposition.v1.json`) and adopter-neutral programs for live claim
   accumulation (`crosscheck-claim`), scope reachability verification
   (`crosscheck-verify-scope.sh`), coverage set arithmetic
   (`crosscheck-coverage.sh`), pre-review mechanical claim execution
   (`crosscheck-run-checks.sh`), gated `repro_cmd` attribution
   (`crosscheck-attribute.sh`), schema and cross-field validation including the
   structured shape-only error channel (`validate-payload.sh`), closed-vocabulary
   loop termination (`crosscheck-decide.sh`), and round N+1 delta creation
   (`crosscheck-next-round.sh`).
2. **Adopter review-harness layer (adopter overlay):** binds the portable
   contract to the instance's installed [Orchestrator], [Agent Policy], and
   [Dev Product] surfaces — providing diff-score triggering, plan-placement
   checks, session-bound operator consent records, strangler-fig migration
   snapshots, vendor-diverse reviewer selection, transport clearance
   recomputation against the instance's repository map, prompt rendering and
   SHA-256 pinning, and bounded re-ask dispatch. Until an adopter promotes any
   of these overlay programs into the framework code root under
   [Standard 15](../15-program-first-procedures/program-first-procedures.md),
   they live in the adopter's declared code roots (`skills/*/scripts` or
   `.eposforge/**/scripts` in the adopter's factory repository, per Standard 15
   requirement 7 and
   [Standard 07](../07-adapter-layout-mirror/adapter-layout-mirror.md)) and are
   verified by the adopter's harness conformance suite.

## Normative requirements

### 1. Three-payload round contract and mechanical stop rule

1. **Three versioned payloads outside every repository.** A cross-agent review
   exchange MUST use three distinct JSON payloads per round — `handoff`
   (`implementer` → `reviewer`), `findings` (`reviewer` → `implementer`), and
   `disposition` (`implementer` → `reviewer` before round N+1) — stored in a
   round-numbered directory outside every git work tree so transient SHAs,
   local paths, and clearance-scoped claims cannot be committed accidentally.
2. **Live append, never end-of-session reconstruction.** The handoff payload
   MUST be opened when review-sized work begins (or on the first recorded claim)
   and appended to while command output is still live. Mechanical claims
   (`class: mechanical`) MUST record an executable `evidence_cmd` and a
   deterministic check type; non-mechanizable assertions MUST be recorded as
   first-class `class: judgment` claims rather than omitted. Discovered tooling
   traps (`traps[]`) and weakest-point hints (`attack_first[]`) SHOULD be
   appended at the moment of discovery.
3. **Diffs by reference and scope reachability.** Handoff payloads MUST pass
   repository changes by `base_sha` and `head_sha` reference in `scope[]`
   rather than inlining diffs. Transport MUST verify that promised commits
   remain reachable on their branch (`scope[].integrity == "ok"`). Once a round
   has been prepared or transported, advancing `head_sha` to mask branch drift
   (refreshing instead of re-verifying) is forbidden.
4. **Complete claim coverage and findings disposition.** A `findings` payload
   is invalid unless `claims_verified[]` records a verdict (`confirmed`,
   `refuted`, or `unverifiable`) for every `claims[].id` in that round's
   handoff. Before round N+1 can open, `disposition` MUST answer every finding
   with `accepted-fixed`, `accepted-deferred` (naming the tracked backlog ID),
   or `rejected` (carrying an explicit rebuttal). Round N+1 MUST carry a delta
   (`base_sha` advanced to round N's `head_sha`, without re-asserting prior
   claims).
5. **Closed-vocabulary mechanical stop rule.** Loop termination MUST be
   evaluated by a deterministic program over closed-vocabulary fields, ignoring
   the reviewer's advisory `verdict`:
   - **Stop** when no `claims_verified[].result == "refuted"`, **and** no
     mechanical claim's pre-run harness check failed, **and**
     `uncovered_scope[]` is empty, **and** no finding has `severity` in
     `{blocker, major}` with effective attribution `introduced-by-change`.
   - **Continue** to round N+1 otherwise, up to a configured round cap
     (`halt`), at which point unresolved findings surface to the operator.

### 2. Review-sizing, score bracketing, plan placement, and consent (adopter harness)

6. **Bracketed review-sizing ("score wins").** Not every edit warrants a
   cross-agent review. The implementer SHOULD declare upfront when work is
   review-sized (`code`, `design`, or `plan`). An adopting instance's installed
   review harness MUST bracket that judgment with a deterministic diff-scoring
   program using a floor and a ceiling over touched file classes, line counts,
   sensitive paths, and multi-repository span:
   - Below the floor: no review is triggered regardless of declaration.
   - Between floor and ceiling: review triggers when declared review-sized.
   - Above the ceiling: review MUST trigger even if declared small — **the score
     wins**.
7. **In-repository plan placement.** Finished implementation plans and design
   artifacts SHOULD reside inside the target repository work tree (for example
   `.eposforge/backlog/plans/`), linked from their [Backlog] item, rather than
   left solely inside a Dev Product's private harness directory or scratchpad
   where diff scoring and cross-agent review cannot see them. An adopter review
   harness that supports plan review SHOULD refuse a declared plan artifact
   located outside every repository work tree.
8. **Up-front session-bound operator consent.** In `supervised` mode, an
   adopter review harness SHOULD ask operator consent for cross-agent review
   once up front per review-sized effort (authorizing bounded rounds up to the
   round cap without per-round prompts) and bind that record to the owning
   agent session rather than globally by backlog ID so stale approvals cannot
   authorize later sessions. Agents MUST NOT record consent on the operator's
   behalf.

### 3. Strangler-fig migration visibility

9. **File-level legacy-shape markers.** In addition to backlog-level
   `Migration:`, `LegacyShapeOf:`, and `TargetShapeOf:` fields, repositories MAY
   mark legacy-shape files at the point of contact either with
   `legacy_shape_of: <slug>` in the file's opening lines (frontmatter or
   header comment) or with `<path> <slug>` entries in an optional
   `.eposforge/legacy-shapes` file (where a trailing `/` covers a directory;
   the file may be omitted or comment-only when no paths are mapped). Every
   `<slug>` MUST correspond to a declared `Migration:` in the [Backlog].
10. **Migration declaration and reviewer snapshot.** When any repository in
    `scope[]` has an active strangler-fig migration, an adopter review harness
    SHOULD require the implementer before round 1 to state whether the change
    touches an active migration and which side (`target` or `legacy`) it
    follows (refusing unknown migration slugs), and SHOULD snapshot active
    migrations plus any touched legacy-marked files into the reviewer context
    so the reviewer evaluates code and plans against the migration's **target
    shape** rather than surrounding legacy code.

### 4. Finalization pipeline, vendor diversity, and execution safety

11. **Ordered pre-dispatch checks (portable programs invoked by adopter finalization).**
    Before spawning a reviewer, the adopter's finalization pipeline MUST run
    the portable contract checks in order: (a) scope reachability verification,
    (b) changed-minus-claimed file coverage set arithmetic, and (c) execution
    of all `class: mechanical` claim commands (plus any standalone
    [Source Control + CI]
    [guidance-conformance](../../01-architecture/02-components/source-control-ci-guidance-conformance.md)
    harness claims, which the implementer MUST NOT edit or drop). Where the
    harness disproves a mechanical claim, that failure overrides any subsequent
    reviewer confirmation.
12. **Vendor-diverse reviewer selection (adopter harness / [Orchestrator]).**
    When selecting a [Dev Product] to sit the `reviewer` chair, the adopter's
    review harness or [Orchestrator] MUST require a cleared adapter whose
    underlying **model vendor** differs from the implementer's model vendor
    (harness CLI identity alone is insufficient when multiple harnesses route
    to the same model vendor). An `unknown` model vendor on either side MUST be
    refused for diversity claims. Same-vendor review is permitted only through
    an explicit, non-silent waiver when all cleared alternate vendors are
    exhausted, and MUST disclose the waiver in the rendered reviewer prompt and
    audit record.
13. **Transport clearance recomputation and prompt pinning (adopter harness).**
    Before rendering or dispatching a review prompt, the adopter's review
    transport MUST recompute the payload's required clearance from the mapped
    repository paths in `scope[]` (and any embedded paths in the payload)
    against the declarations in [Agent Policy], refusing understated stamped
    clearances or under-cleared reviewers unless the payload is explicitly
    redacted to the reviewer's tier. The rendered prompt MUST be pinned by
    SHA-256 (`prompt_sha256`) so post-preparation edits invalidate dispatch.
14. **Bounded shape-only re-ask (portable validator + adopter harness).** When
    a returned `findings` payload fails JSON Schema shape validation alone (for
    example a renamed property key, reported via the portable validator's
    exit-3 channel) while breaking no cross-field integrity rule (every handoff
    claim still has a verdict), the adopter's review harness MAY re-ask the
    same pinned reviewer at most once with the validator's structured error
    output appended. Missing claim verdicts or cross-field failures MUST fail
    outright without re-ask.
15. **Gated inbound command execution.** Executing a reviewer-supplied
    `repro_cmd` on the host to verify `introduced-by-change` versus
    `pre-existing` attribution is an inbound untrusted execution path. The
    attribution tool MUST print every `repro_cmd` and refuse execution unless
    explicitly authorized by operator flag or environment policy, bounding
    execution time and captured output size. Without execution permission,
    attribution remains unverified rather than trusted.

## Conformance

- **Pattern repository conformance** (verifies this standard and the portable
  contract layer shipped in `.eposforge/crosscheck-schemas/`):
  - `rg "16-cross-agent-review" 04-standards/README.md AGENTS.md`
  - `python3 .eposforge/source-control-ci/github-and-actions/scripts/check-doc-classification.py 04-standards/16-cross-agent-review/cross-agent-review.md`
  - `python3 .eposforge/source-control-ci/github-and-actions/scripts/check-component-links.py --check`
  - `bash "${EPOSFORGE_HOME:-.}/.eposforge/crosscheck-schemas/test.sh"` (covers
    requirements 1–5, 11a–c, 14's validator exit-3 shape-only channel, and 15
    with zero LLM calls)
- **Adopter review-harness conformance** (required of an adopting instance that
  installs a cross-agent review harness over the portable contract):
  - Deterministic, no-LLM regression suites in the adopter's declared code
    roots (`skills/*/scripts` or `.eposforge/**/scripts`, per Standard 15
    requirement 7) MUST verify requirements 6 and 11–14: diff-score ceiling
    override ("score wins"), ordered pre-dispatch execution of scope
    verification → coverage → mechanical claims before reviewer spawn,
    model-vendor diversity (including `unknown` model-vendor refusal and
    explicit non-silent waiver disclosure), transport clearance recomputed from
    mapped repository paths refusing understated stamped clearance or
    under-cleared reviewers, prompt SHA-256 pinning across prepare and
    dispatch, and bounded single re-ask on validator exit 3 without re-asking
    missing claim verdicts.
  - Where the adopter installs automated plan-review, consent, and migration
    hooks (requirements 7–8 and 10), no-LLM tests SHOULD also verify refusal of
    declared plan paths outside every git work tree, session-bound consent
    isolation across concurrent windows, and target-shape migration context
    rendering.
- **Recall probe after ingest:**
  - "How does cross-agent review work in EposForge, when does it trigger, and
    how does it handle strangler-fig migrations and clearance?" MUST name the
    three payloads, the closed-vocabulary mechanical stop rule, the split
    between the portable contract layer and the adopter review-harness overlay,
    diff-score bracketing with in-repo plan placement, strangler-fig migration
    snapshots, and model-vendor diversity under recomputed transport clearance.

## Related

- [../14-session-chairs/session-chairs.md](../14-session-chairs/session-chairs.md) —
  defines the `implementer` and `reviewer` judgment seats whose collision makes
  this contract necessary.
- [../10-ungameable-gate/ungameable-gate.md](../10-ungameable-gate/ungameable-gate.md) —
  standing done-gates in CI; distinct from review-time claims.
- [../15-program-first-procedures/program-first-procedures.md](../15-program-first-procedures/program-first-procedures.md) —
  known verification, coverage, stop-rule, and adopter-overlay scoring/gate
  steps live in programs, while irreducible severity and design judgment stay
  with the reviewer.
- [../../.eposforge/crosscheck-schemas/README.md](../../.eposforge/crosscheck-schemas/README.md) —
  the portable contract layer: reference JSON Schemas (`handoff.v1.json`,
  `findings.v1.json`, `disposition.v1.json`) and adopter-neutral payload,
  coverage, check-runner, attribution, validation, next-round, and stop-rule
  programs (adopter routing, scoring, consent, and dispatch sit in the
  adopter's overlay).
- [Dev Product] — the surface on which `implementer` and `reviewer` sit.
- [Orchestrator] — selects a vendor-diverse, cleared reviewer adapter.
- [Agent Policy] — defines repository clearance tiers and model-vendor trust.
- [Source Control + CI] — hosts the standing
  [Test runner](../../01-architecture/02-components/source-control-ci-test-runner.md)
  and standalone
  [Guidance conformance](../../01-architecture/02-components/source-control-ci-guidance-conformance.md)
  checker that feeds harness-authored claims into review.
- [Backlog] — declares `Migration:` slugs and links in-repository plans.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Dev Product]: ../../01-architecture/02-components/dev-product.md
[Orchestrator]: ../../01-architecture/02-components/orchestrator.md
[Agent Policy]: ../../01-architecture/02-components/agent-policy.md
[Source Control + CI]: ../../01-architecture/02-components/source-control-ci.md
[Backlog]: ../../01-architecture/02-components/backlog.md

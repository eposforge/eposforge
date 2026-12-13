---
doc_kind: architecture-contract
scope: eposforge-pattern
maturity: draft
source_of_truth: yes
---

# Operator Portfolio

## Purpose

The record of the operator's efforts, and the rule for what reaches the
operator about them.

An effort is a body of work the operator ranks against a long-term aim.
It is wider than a backlog item and wider than a Product: a backlog item
or a Product hangs under an effort when one exists. Each effort has the
outcome the operator named, the aim it serves, an importance and a
priority the operator sets, a clearance level, a named lead, and
membership in the in-motion list the operator selected. The in-motion list is the
set of efforts in motion now. The operator screen that shows it is the
in-motion screen.

The operator is allowed to see every thread, worker, and note. The
operator's attention is limited. This contract says what the face of a
card holds so the operator can tell whether each effort on the in-motion list
is on the outcome they named, and can put their judgment where it
changes that outcome, without rebuilding the effort from its threads.
Everything else stays one step underneath, and stays openable.

Operator screens that show this record are [Operator Surface] screens. Deleting an
operator screen leaves the record.

## Contract

Any Adapter for this slot must:

- **Persist the record independent of any operator screen.** Efforts, ranks,
  ceilings, the in-motion list, and when the operator last looked survive the
  end of a session and the deletion of an operator screen. The Adapter declares
  where the record is stored, so [Backup / Data Resilience] can cover
  it.
- **Keep operator-owned fields operator-owned.** The outcome, the aim,
  importance, priority, the lead, in-motion list membership, ceilings, and
  clearance change only when the operator changes them, or when the
  operator accepts a proposal from a review. An agent, including the
  lead, cannot write these fields, and cannot lower an effort's
  clearance. A busy effort does not raise its own importance.
- **Record three kinds of lead, and one card face.** A lead is one of:
  a session the operator is in (`operator-session`), a worker the
  [Orchestrator] dispatched (`dispatched-worker`), or a handoff to a
  worker elsewhere (`handoff`). The card face has the same shape in all
  three cases. For a handoff, the face is filled from the handoff's
  recorded state. The operator does not enter the worker's session to
  learn that state.
- **Leave staffing inside a sub-task to the Dev Product that holds it.**
  The operator names the lead. For a `dispatched-worker`, that name is
  a worker the [Orchestrator] has dispatched or will dispatch. The
  Orchestrator does not write the lead field. Decomposing an effort
  into sub-tasks and selecting a Dev Product for each is the
  Orchestrator's job. How that Dev Product staffs workers inside one
  sub-task is its own judgment. This record holds the ceilings. It does
  not hold a staffing plan, and a worker count on the face is not an
  instruction.
- **Treat a mark as real only against a ceiling the operator set.** A
  slip or a balloon is computed against a date, a token budget, or a
  promise the operator authorized. A plan an agent assumed is not a
  ceiling.
- **Fill the card face from records.** A face that only one harness's
  hook can produce is non-conformant. A counter is shown only when a
  record correlated to the effort exists in a slot named in
  `face_sources`. A counter with no such record is shown as absent, and
  absence is conformant. The face of each effort on the in-motion list holds:
  - the standing sentence, against the outcome the operator named;
  - what changed since the operator last looked, or an explicit
    statement that nothing changed;
  - each ceiling the operator set, and beside it the counter when a
    record supplies one. A token figure is a metric the
    [Inference Layer] reported to [Audit & Observability] for a call
    correlated to the effort. A lead that did not call the Inference
    Layer has no token figure, and the face does not invent one. A
    worker count is a count in an audit record or an Orchestrator
    dispatch record correlated to the effort. Workers a Dev Product
    spawned inside one sub-task count only when that Adapter emitted
    the count to Audit. A session is not a source;
  - risks, each with a severity, a next step that names who has it, and
    the source fact the severity was drawn from;
  - decisions that are the operator's, or an explicit statement that
    there are none — a question someone else must answer is work on the
    effort, not a decision on the face;
  - a capped list of what is coming, each entry a statement and a why.
- **Keep every judgment showable.** The standing sentence, a severity,
  and a slip are judgments. Each one on the face cites a record the
  operator can open. A counter cites the audit or dispatch record it
  was read from.
- **Order the in-motion list for one look.** On the in-motion screen, a card with a decision waiting, or
  a ceiling blown, is ordered ahead of a quiet card. Quiet cards stay
  readable. The Adapter declares `coming_cap`. A cap that forces the
  in-motion list to be read as its threads is non-conformant.
- **Record a clearance on every effort, and keep one portfolio.**
  Efforts that cannot share an operator screen still share this record. Each effort
  carries the clearance level of its content. An operator screen on an
  [Operator Surface] instance shows only efforts that instance's
  clearance covers. A read by an agent returns only efforts that agent
  is cleared for. The operator's own read is bounded by the operator's
  clearance. An operator screen does not name the efforts it omitted.
- **Show the portfolio as its own face, inside that clearance.** That
  face is the aims the operator screen may show, the efforts under each aim in
  importance order, and a mark for the efforts on the in-motion list. An aim
  is omitted, and not named, when every effort under it is omitted.
  Its essential is the mismatch: an important effort with no card,
  or a card whose effort ranks low. Priority may move because a deadline
  or a promise is due while importance stays where the operator set it.
  This face does not repeat the card's counters, risks, or decisions.
  Efforts with no aim, and efforts that are parked, are one step
  underneath and remain openable to a reader cleared for them.
- **Declare the interrupt, and let the conversation channel enforce
  it.** [Operator Conversation] stays quiet unless waiting would break a
  promise the operator owns or let an irreversible step happen. This
  slot is where that condition is declared. [Agent Policy] still decides
  whether the step is allowed. The Adapter emits an
  [Audit & Observability] event when the condition becomes true, and
  when the operator changes importance, the in-motion list, a ceiling, a lead,
  or a clearance.

## Required Adapter metadata

In addition to the universal fields in
[../00-adapter-pattern/adapter-pattern.md](../00-adapter-pattern/adapter-pattern.md):

- `record_store` — where efforts, ranks, ceilings, clearance, and the
  in-motion list are stored, and how a read is bounded by the clearance of the
  caller.
- `lead_kinds` — which of `operator-session`, `dispatched-worker`, and
  `handoff` this Adapter can record. All three are required for a
  conformant Adapter.
- `face_sources` — the slots the card face may read counters and deltas
  from. Token figures are read from Audit & Observability, which is
  where the Inference Layer reports them when a call went through that
  slot. A face source that exists only as one harness's hook is
  non-conformant.
- `coming_cap` — the maximum number of "what is coming" lines on one
  card face.

## Boundaries

- **Is:** the record of efforts, ranks, the in-motion list, ceilings, and the
  rule for what a card face and the portfolio face show.
- **Is not:** the [Operator Surface]. An operator screen shows this record. The
  in-motion screen is the operator screen that shows the in-motion list. It is
  not where the record lives.
- **Is not:** the [Orchestrator]. The Orchestrator decomposes an
  effort's work into sub-tasks and selects a Dev Product for each. It
  does not name the lead, hold the rank, choose the in-motion list, or decide
  what reaches the operator, and it does not direct how a Dev Product
  staffs workers inside one sub-task.
- **Is not:** [Agent Policy]. Agent Policy decides what an agent may do.
  This slot decides what the operator is shown, and when a turn may
  interrupt.
- **Is not:** the [Backlog]. Work items may hang under an effort. Aims,
  importance, the in-motion list, and the card face are not work items. A
  review over the backlog may propose ranks for the efforts that come
  from it. The operator accepts or leaves the rank.
- **Is not:** [Operator Conversation]. The conversation carries turns.
  This slot says when a turn is allowed to interrupt.
- **Is not:** a [Dev Product]. Leads and workers are Dev Products, or
  handoffs to them. This slot names the lead. It does not do the work.

## Reference implementations

No adapter is installed. An operator screen that shows this record is an
[Operator Surface] screen and is not an Adapter of this slot. The in-motion
screen is that screen when it shows the in-motion list.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Operator Surface]: ./operator-surface.md
[Backup / Data Resilience]: ./backup-resilience.md
[Orchestrator]: ./orchestrator.md
[Inference Layer]: ./inference.md
[Audit & Observability]: ./audit-observability.md
[Operator Conversation]: ./operator-conversation.md
[Agent Policy]: ./agent-policy.md
[Backlog]: ./backlog.md
[Dev Product]: ./dev-product.md

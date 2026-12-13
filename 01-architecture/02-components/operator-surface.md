---
doc_kind: architecture-contract
scope: eposforge-pattern
maturity: draft
source_of_truth: yes
---

# Operator Surface

## Purpose

Durable operator screens that an agent creates and edits for the operator:
a review table, a dashboard, an editable list, a rendered diagram. The
operator opens them in a browser or a desktop viewer, and they are still
there after the agent session that made them has ended.

The slot exists because agent-written operator screens carry factory and product
data out of the session and onto a server. Who can reach that server,
which session may change an operator screen, and what the viewer reports home are
security decisions, not display choices. This contract makes each one
declared.

## Contract

Any Adapter for this slot must:

- **Persist operator screens beyond the session.** An operator screen survives the end of the
  session that wrote it and a restart of the Adapter. The Adapter
  declares where operator screens are stored, so [Backup / Data Resilience] can
  cover them.
- **Record which session owns each operator screen.** Every operator screen carries the
  identity of the session that created it and of the session that last
  wrote it, using the correlation fields of the
  [Chat Event Schema](../../04-standards/13-chat-event-schema/chat-event-schema.md)
  (`session_id`, plus `workspace_id` where known). The Adapter declares
  whether a session other than the owner may write to an operator screen; a write
  it does not permit is refused, not merged.
- **Hold the auth and network boundary.** A self-hosted instance is
  reachable only on a private network and requires a token on every
  request — operator screens, assets, and any API alike; nothing is served
  unauthenticated. The token is resolved through
  [Secrets & Key Management]. A vendor-hosted instance (operator screens kept on
  the vendor's service) is conformant only for content whose clearance
  permits that vendor's `privacy_posture`.
- **Declare telemetry and keep it off by default.** The Adapter states
  what it reports and to whom. In an adopter instance, telemetry is off
  before the first operator screen is shown; turning it on is a recorded operator
  decision.
- **Declare the back channel.** Whether an operator's change on an operator screen
  can reach the owning session is declared (`back_channel`). Where it
  can, the change reaches that session only, and is recorded in
  [Interaction Capture]. Whether it is recorded as a conversation turn
  or as its own event kind is open (see Open questions).
- **Run one instance per clearance level.** An instance's access token
  typically covers the whole server, and its channels, folders, or
  boards are not a security boundary: whoever holds the token can read
  every operator screen. Operator screens at different clearance levels therefore never share
  an instance; an instance's token is given only to agents cleared for
  that instance's level; and an operator screen goes only to an instance whose
  clearance covers its content. The exception is an Adapter
  whose own isolation between tenants is a real security boundary —
  separate credentials per tenant, enforced server-side — declared as
  such in its metadata.
- **Allow several harnesses' sessions on one instance.** Sessions from
  different harnesses may write operator screens to the same instance when all of
  them are cleared for its level (operator decision, 2026-12-06). The
  clearance rule above bounds what an instance holds; per-screen
  ownership bounds who may change an operator screen. Splitting instances by
  harness adds servers without adding a boundary.
- **Declare deployment facts per instance, not per product.** One
  Adapter may serve several products — factory supervision and a
  product the factory builds — but each *instance* declares its own
  `network_scope`, `auth_mode`, and clearance, because those are what
  bound the data on it.
- **Emit [Audit & Observability] events** for operator screen create, update, and
  delete, with the owning session.

## Required Adapter metadata

In addition to the universal fields in
[../00-adapter-pattern/adapter-pattern.md](../00-adapter-pattern/adapter-pattern.md),
declared **per instance**:

- `operator_screen_format` — what an operator screen is written as (HTML, Markdown, a
  component format, a canvas document).
- `back_channel` — `none`, or the protocol by which an operator's change
  reaches the owning session.
- `network_scope` — `private-network` | `vendor-hosted`.
- `auth_mode` — how every request is authenticated (bearer token,
  per-user sign-in, vendor account). `none` is non-conformant.
- `telemetry` — what is reported and to whom, and its state in this
  instance (`off` is the required default in an adopter instance).
- `clearance` — the clearance level of the data this instance may hold.
- `tenant_isolation` — `none` (the default assumption) or a description
  of the server-side boundary that lets one instance hold more than one
  clearance level.

## Boundaries

- **Is:** durable operator screens agents make for the operator, and the
  server or service that holds them.
- **Is not:** a system of record. An operator screen shows records; it is not where
  they live. Deleting an operator screen never deletes a record, and a record never
  exists only on an operator screen.
- **Is not:** [Spec Input]. An operator may shape a request on an operator screen,
  but the operator screen is not the normalizer.
- **Is not:** the [Orchestrator]. An operator screen does not route work; a back
  channel reaches only that screen's owning session.
- **Is not:** a [Dev Product]. The agents that write operator screens are Dev
  Products.
- **Is not:** [Audit & Observability]. Audit shows factory events;
  this slot holds operator screens made for the operator.
- **Is not:** the per-session context lens (`EF-034`), which shows a
  session's assembled context on request. The lens may be rendered on an
  operator screen; it is not owned by this slot.
- **Is not:** the [Operator Conversation]. The conversation is the turn;
  an operator screen outlives it. A product offering chat beside operator screens registers as
  two Adapters, one per slot, per the
  [Adapter Pattern](../00-adapter-pattern/adapter-pattern.md).
- **Is not:** the [Operator Portfolio]. An operator screen may show the portfolio
  and its cards. The efforts, the ranks, the in-motion list, and the rule for
  what the face shows live in that slot. The operator screen that shows the
  in-motion list is the in-motion screen. Deleting an operator screen leaves them.

## Reference implementations

- **Television** (`telepath-computer/television`, MIT): a server that
  runs beside the agent, a skills bundle that teaches agents to write
  operator screens to it, and a browser or desktop viewer. In its supported
  release it is one-way, agent to viewer (`back_channel: none`). An
  experimental, opt-in ACP bridge is one shape a back channel could
  take; it is not part of the supported release. Check its telemetry
  default before the first operator screen.
- **Vendor-hosted artifact screen:** an operator screen a vendor's agent client
  publishes to the vendor's own service. `network_scope:
  vendor-hosted`; conformant only for content cleared for that vendor.
- **Agent-written browser screens:** operator screens an agent writes and serves one
  at a time for the operator to read and edit, as adopters already do.
  They fill this slot in fact, and each must meet the contract like any
  other instance.

## Open questions

- Whether an operator's edit on an operator screen that flows back to the owning session
  is a conversation turn (carried and captured under
  [Operator Conversation]) or its own event kind.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Backup / Data Resilience]: ./backup-resilience.md
[Secrets & Key Management]: ./secrets-key-management.md
[Interaction Capture]: ./interaction-capture.md
[Audit & Observability]: ./audit-observability.md
[Spec Input]: ./spec-input.md
[Orchestrator]: ./orchestrator.md
[Dev Product]: ./dev-product.md
[Operator Conversation]: ./operator-conversation.md
[Operator Portfolio]: ./operator-portfolio.md

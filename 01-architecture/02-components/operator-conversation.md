---
doc_kind: architecture-contract
scope: eposforge-pattern
maturity: draft
source_of_truth: yes
---

# Operator Conversation

## Purpose

The turn-taking channel between the operator and the factory. The
operator says something (typed or spoken), the turn reaches an agent
session, and the answer comes back. A chat window, a vendor's own agent
client shown in a terminal pane, and a voice front end are all
Adapters for this slot.

The slot exists because the operator tier is not wholly open once
agents answer in it. A conversation front end can quietly become a
second router of work, can drive a subscription-authenticated harness in
a way its vendor's terms forbid, and can let turns bypass the record.
This contract closes those three paths. The operator's own tools —
editor, terminal, browser — stay open and are not Adapters of anything.

Voice is a **modality** of this slot, not a slot of its own. Swapping a
voice front end does not change what a turn is, who routes it, or where
it is recorded.

## Contract

Any Adapter for this slot must:

- **Carry each turn to a session it does not run itself.** The session
  belongs to a [Dev Product] (an agent harness). The Adapter carries
  turns in and answers out; it does not host the agent loop.
- **Never choose the harness itself.** Which harness takes a turn is
  either the operator's explicit pick (a named target, a pane, a
  selector the operator sets) or the [Orchestrator]'s routing. An
  Adapter that decides on its own — by content, cost, load, or any
  heuristic — is acting as an Orchestrator and must be registered and
  governed as one, not as this slot.
- **Use subscription or OAuth auth only inside the vendor's own
  client.** A turn may run on a harness's subscription auth only when it
  runs inside that vendor's own client — for example the vendor's CLI
  shown in a terminal pane that the Adapter displays but does not
  script (no keystroke injection, no screen scraping to drive it). A
  harness reached any other way — through its SDK, through ACP, or
  through a third-party wrapper — requires API-key auth, **even in
  `supervised` mode**. This applies the ToS threshold in
  [autonomy-modes.md](../03-autonomy-modes/autonomy-modes.md#the-tos-threshold)
  to the conversation path: driving a harness from outside its client
  is automated access whether or not a human is watching.
- **Send every turn to [Interaction Capture].** Both halves — what the
  operator said and what came back — reach the capture store, either
  through the Adapter's own emitter or through a declared collector
  over the harness's native transcript. A turn with no capture path is
  non-conformant.
- **Route voice through the [Inference Layer].** Speech-to-text and
  text-to-speech are model calls and go through an Inference Layer
  Adapter, so their privacy posture is declared and enforced like any
  other inference. A spoken turn is captured as its transcript, in the
  same record shape as a typed turn, marked with its modality.
- **Always-listening voice is allowed.** A wake-word or
  always-listening voice mode is in scope (operator decision,
  2026-12-06). It is still a `voice` modality under every rule above:
  its speech calls go through the Inference Layer at a declared privacy
  posture, and the turns it carries are captured.
- **Hand long answers to an operator screen.** When an answer will not read well
  aloud (a table, a diff, a long list), a voice turn may put the answer
  on an [Operator Surface] screen and speak only a pointer to it.
- **When an [Operator Portfolio] Adapter is installed, hold turns that
  an effort starts.** A reply to a turn the operator just sent needs no
  portfolio and no extra software. A turn an effort initiates waits,
  unless the portfolio says waiting would break a promise the operator
  owns or let an irreversible step happen. [Agent Policy] still decides
  whether that step is allowed. With no portfolio Adapter installed,
  this rule does not apply.
- **Read harness credentials only via [Secrets & Key Management]**, and
  emit [Audit & Observability] events for session open, turn carried,
  and harness selected (with who selected it: operator or
  Orchestrator).

## Required Adapter metadata

In addition to the universal fields in
[../00-adapter-pattern/adapter-pattern.md](../00-adapter-pattern/adapter-pattern.md):

- `modalities` — subset of `{text, voice}`.
- `harnesses_reachable` — one entry per harness the Adapter can carry
  turns to, each with:
  - `harness` — the [Dev Product] Adapter name.
  - `reached_via` — `vendor-client-pane` | `sdk` | `acp` | `wrapper`.
  - `auth_kind` — `subscription` | `api-key`.
  - `tos_check` — the harness's `autonomy_tos_posture`, and whether
    the pair (`reached_via`, `auth_kind`) is permitted by it.
    `subscription` with anything other than `vendor-client-pane` fails
    this check.
- `harness_selection` — `operator` | `orchestrator` | both. No other
  value is conformant.
- `capture_path` — how turns reach Interaction Capture: `adapter-emits`
  (the Adapter writes Chat Event Schema records) or
  `transcript-collector` (naming the collector over the harness's own
  store).
- `session_protocol` — `none` | `acp` | other named protocol, when the
  Adapter talks to sessions through a protocol rather than a pane.
- `voice_inference` — when `voice` is a modality: the Inference Layer
  Adapter(s) used for speech-to-text and text-to-speech, and their
  `privacy_posture`.

## Boundaries

- **Is:** the channel that carries operator turns to agent sessions and
  answers back.
- **Is not:** [Spec Input]. A conversation may *produce* Spec Input —
  the operator talks a request into shape and an agent writes it down —
  but the conversation is not the normalizer and does not validate or
  decompose intent.
- **Is not:** the [Orchestrator]. It never routes work between
  harnesses on its own judgment (see Contract).
- **Is not:** a [Dev Product]. The harnesses it reaches are Dev
  Products; it does not run an agent loop.
- **Is not:** [Audit & Observability]. Audit records factory events;
  this slot carries conversation, whose content is recorded by
  [Interaction Capture].
- **Is not:** the per-session context lens (`EF-034`), which shows what
  context a session assembled, on request. A conversation Adapter may
  open that lens; it does not own it.
- **Is not:** the [Operator Surface]. Operator screens are durable and outlive the
  turn; a conversation is the turn. A product that offers chat beside
  operator screens is one product registered as **two Adapters**, one per slot,
  keeping the one-slot-per-Adapter rule in the
  [Adapter Pattern](../00-adapter-pattern/adapter-pattern.md). The
  composed client is not a slot.
- **Is not:** the [Operator Portfolio]. The portfolio says when a turn
  may interrupt. This slot carries the turn.

## Reference implementations

- **Minimal Adapter:** a vendor's own CLI or desktop client, used
  directly. It reaches one harness (its own), on subscription auth,
  inside the vendor's client, with capture by a transcript collector.
  It satisfies every rule above with no extra software.
- **Terminal-pane host:** a client that shows several vendors' CLIs in
  panes the operator switches between. Harness choice is the operator's
  pane pick; each pane is `vendor-client-pane` and keeps its vendor's
  auth.
- **Protocol-driven client:** a chat front end that drives harnesses
  through ACP or an SDK. Conformant only on API-key auth, per the
  Contract. ACP is a candidate `session_protocol`.
- **Voice front end:** a speech layer over any of the above, with
  speech calls through the Inference Layer.

## Open questions

- Whether an operator's edit on an [Operator Surface] screen that flows
  back to a session is a conversation turn (and so carried and captured
  by this slot) or its own event kind. See the matching question in
  [operator-surface.md](operator-surface.md#open-questions).

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Dev Product]: ./dev-product.md
[Orchestrator]: ./orchestrator.md
[Interaction Capture]: ./interaction-capture.md
[Inference Layer]: ./inference.md
[Operator Surface]: ./operator-surface.md
[Operator Portfolio]: ./operator-portfolio.md
[Agent Policy]: ./agent-policy.md
[Secrets & Key Management]: ./secrets-key-management.md
[Audit & Observability]: ./audit-observability.md
[Spec Input]: ./spec-input.md

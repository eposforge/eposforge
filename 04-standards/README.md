---
doc_kind: standard-index
scope: eposforge-pattern
maturity: adopted
source_of_truth: yes
---

# Adopted Standards

This section is the source of truth for cross-cutting standards adopted by EposForge.

## Standards

- [00-standards-meta/standards-meta.md](00-standards-meta/standards-meta.md)
- [01-naming-conventions/naming-conventions.md](01-naming-conventions/naming-conventions.md)
- [02-ontology-taxonomy/ontology-taxonomy.md](02-ontology-taxonomy/ontology-taxonomy.md)  (supersedes the previous vocabulary standard)
- [03-agent-skills/agent-skills.md](03-agent-skills/agent-skills.md) — creating and editing skills; skill vs tool vs runbook vs prompt pack
- [04-mcp/README.md](04-mcp/README.md) — MCP-first: consume existing MCP and expose factory store verbs as tools
- [05-canonical-doc-sources/README.md](05-canonical-doc-sources/README.md) — AGENTS.md as canonical entry; IDE files are thin pointers
- [06-research-mirror/research-mirror.md](06-research-mirror/research-mirror.md)
- [07-adapter-layout-mirror/adapter-layout-mirror.md](07-adapter-layout-mirror/adapter-layout-mirror.md)
- [08-agent-coding-guidelines/agent-coding-guidelines.md](08-agent-coding-guidelines/agent-coding-guidelines.md)
- [09-paired-detection/paired-detection.md](09-paired-detection/paired-detection.md)
- [10-ungameable-gate/ungameable-gate.md](10-ungameable-gate/ungameable-gate.md)
- [11-paired-change-enforcement/paired-change-enforcement.md](11-paired-change-enforcement/paired-change-enforcement.md) — fail-closed CI so Product Living Specs stay current (product registry, code⇒Spec gate, exemptions, Spec-derived tests)
- [12-code-surface-encapsulation/code-surface-encapsulation.md](12-code-surface-encapsulation/code-surface-encapsulation.md) — conversational-first delivery; encapsulate deterministic code/UI so code-structure graphs stay scopable
- [13-chat-event-schema/chat-event-schema.md](13-chat-event-schema/chat-event-schema.md) — normalized Interaction Capture record (schema_version, provenance, identity, training_eligible, dedupe_key)
- [14-session-chairs/session-chairs.md](14-session-chairs/session-chairs.md) — session chairs vs component roles vs skills vs tools; CLI-agnostic selector
- [15-program-first-procedures/program-first-procedures.md](15-program-first-procedures/program-first-procedures.md) — known procedures live in a program, not a skill; vehicle classification; names no programming language
- [16-cross-agent-review/cross-agent-review.md](16-cross-agent-review/cross-agent-review.md) — cross-agent review contract (three payloads, mechanical stop rule, diff-score bracketing, in-repo plan placement, strangler-fig migration visibility, model-vendor diversity, recomputed transport clearance)

## Superseded standards

Superseded standards are removed from the active `04-standards/` tree to keep the directory readable (see the rule in `00-standards-meta/standards-meta.md`). Supersession is recorded in the replacement standard's `Status` section. The full prior content remains available in git history.

Additional standards are added here as they are adopted.

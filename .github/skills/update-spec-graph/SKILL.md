---
name: update-spec-graph
description: Updates the Cognee Spec Graph (Component 6) knowledge graph. When the operator asks to update or rebuild the KG, say you will wipe the graph and rebuild it, ask for the go-ahead, and on a yes do both. Incremental sync is only for specific document changes with the ontology unchanged. Also use when recall is stale, the graph looks wrong, or entities are not ontology-anchored.
---

Thin wrapper for the canonical repo-level skill.

- Canonical skill: [../../../skills/update-spec-graph/SKILL.md](../../../skills/update-spec-graph/SKILL.md)

Use the canonical skill for all Spec Graph update behavior — it owns both the
incremental sync path and the full rebuild path, and decides which a given
change requires.

---
doc_kind: runbook
scope: eposforge-pattern
maturity: adopted
source_of_truth: yes
---

# `/modifyef` — Reconcile and apply design changes
Use this workflow when the user provides a description of additions, deletions, or edits to the EposForge architecture.

1.  **Research & Reconcile:**
  *   Query `cognee` to identify current components, adapters, and relationships affected by the requested change.
  *   Compare the requested state with the existing design to identify contradictions or missing dependencies.
2.  **Clarify:**
  *   Prompt the user for clarification if the intent is ambiguous (e.g., if a new entity should be a `component` or an `adapter`, or which `phase` it matures to).
3.  **Implement (Graph-Influence Checklist):**
  *   **Reserved Taxonomic Kinds + Domain Terms:** Use the node kinds from the knowledge taxonomy (`pillar`, `group`, `component`, `concept`, `guidance`, `tenet`) exactly when tagging in prose or docs. Use domain ontology terms (`component`, `adapter`, `phase`, etc.) for the pattern itself. The distinction and canonical list live in `00-vision/01-ontology.ttl` (see maintain-ontology skill and owl-turtle-primer for SKOS/OWL guidance). Definitions are in the TTL.
  *   **Relationship Keywords:** Use these exact keywords so Cognee's ontology-grounded extraction maps edges correctly:
    *   `FULFILLS_SLOT`: "fulfills", "fills slot", "candidate adapter".
    *   `DEPENDS_ON`: "depends on", "dependency", "requires".
    *   `MATURES_TO`: "matures", "operational at phase", "graduation".
    *   `GOVERNED_BY`: "governed", "enforced by", "policy".
    *   `IMPLEMENTS`: "implements", "implementation of".
    *   `KIND`: node kind discriminator (pillar|group|component|concept|guidance|tenet).
    *   `LIFECYCLE_STATUS`: lifecycle state of a Concept/Guidance/Tenet (proposed|adopted|retired).
  *   **Living Spec Contract:** If creating or updating a spec (e.g., `.eposforge/SPEC.md` or `01-architecture/02-components/*.md`), ensure it contains: Purpose, Observable Behavior, Inputs/Outputs, Dependencies, Non-functional Bounds (Metadata Table), and Versioning Policy.
  *   **Metadata Tables:** Ensure every Adapter and Component doc includes a machine-readable metadata table per the [Adapter Pattern](../../01-architecture/00-adapter-pattern/adapter-pattern.md).
4.  **Validate & Rebuild:**
  *   Once files are updated, offer to perform the required steps to rebuild the Spec Graph. If the ontology changed, or the operator asked to update the knowledge graph, use the wipe-then-rebuild plan in `skills/update-spec-graph/SKILL.md`. Do not run the reload on the existing graph.
      - Cognee, documents only, ontology unchanged: from `"${EPOSFORGE_HOME:?set EPOSFORGE_HOME}"/.eposforge/spec-graph/cognee/sync`, run `epos-secrets uv run cognee-sync --modified <changed-files>` (see sync/README.md for setup; use `--added` for new files, `--deleted` for removed files)
      - GraphRAG (fallback): `python "${EPOSFORGE_HOME:?set EPOSFORGE_HOME}"/.eposforge/secrets-key-management/bin/epos-secrets -- bash "${EPOSFORGE_HOME:?set EPOSFORGE_HOME}"/.eposforge/spec-graph/graphrag/scripts/rebuild.sh` (secrets are declared in `.eposforge/secrets-key-management/sops-age/secrets.toml`)

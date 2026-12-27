---
doc_kind: standard
scope: eposforge-pattern
maturity: adopted
source_of_truth: yes
---

# MCP-First Routing Standard

## Status

- adopted: 2026-07-17
- revised: 2026-08-19 (two duties: consume existing MCP, and expose factory
  system-of-record verbs as first-class tools)
- revised: 2026-11-18 (requirement 8: a written procedure for adopting an
  outside server, and the outside-recipient rule)
- revised: 2026-12-27 (requirement 9: load a server only where it is used)
- supersedes: none
- declined-options:
  - embedding integration logic in bash scripts or standalone CLI tools
    when an MCP abstraction applies
  - "MCP is only Spec Graph recall" — declined; recall is one verb.
    Agent verbs on a factory system of record are Tool Transport tools
    too
  - "each MCP server must be its own Living Spec repository before it
    counts" — declined at pattern level. A thin MCP adapter over an
    existing API or CLI is valid. An instance MAY raise that bar; the
    pattern MUST NOT, because the bar is how verbs stay as skills
- spec-version: n/a

## Scope

This standard governs how agents access capabilities: semantic
retrieval **and** actions against factory systems of record. MCP is
the default [Tool Transport] protocol. Other transports are acceptable
when the [Tool Transport] contract is met.

It does not govern skill layout
([agent-skills](../03-agent-skills/agent-skills.md)) or session chairs
([session-chairs](../14-session-chairs/session-chairs.md)).

## Normative requirements

1. **Two duties.** Adopters MUST (a) **consume** MCP servers that
   already exist rather than re-wrapping them, and (b) **expose**
   agent verbs on a factory system of record as first-class Tool
   Transport tools (MCP tools or an equivalent registered function
   with a schema). Duty (a) alone is not conformance.
2. **MCP is the Authoritative Source when it exists.** If a
   capability, index, or context is exposed via an MCP server, agents
   MUST use that surface rather than reinventing integration scripts,
   hitting databases directly, or assuming filesystem structures.
3. **Route semantic retrieval through MCP.** When an agent needs
   semantic information, domain knowledge, or contextual rules, it
   MUST route the query through the configured MCP server. Local
   filesystem searches (`rg`, `find`) are reserved for deterministic
   structural checks, not semantic questions.
4. **Factory store verbs are tools.** An agent verb on a factory
   system of record (the factory source-control host, Spec Graph,
   Working Memory, and any other factory store the Tool Transport
   contract names) MUST be a registered transport tool. A skill that
   only documents shell flags against that store is non-conformant;
   see [agent-skills](../03-agent-skills/agent-skills.md) requirement 4.
5. **Thin adapters are valid.** A thin MCP server over an existing
   HTTP API or CLI FULFILLS_SLOT [Tool Transport] for that capability.
   The pattern does not require a new product repository per wrapper.
6. **Avoid Hardcoded Abstractions.** Agents MUST NOT build bespoke
   scripts to query a graph or store if an MCP tool is available.
7. **Graceful Degradation.** If an MCP server is unreachable, agents
   MUST notify the operator and fall back to file-based tools (where
   applicable) rather than silently failing or providing ungrounded
   responses.
8. **Adopting an existing server is a procedure, not a one-off.**
   Duty (a) is met repeatedly as outside servers are taken on. An
   adopter MUST keep one written procedure for adopting an outside MCP
   server, and each adoption MUST record:
   - the version taken, with its dependencies locked, and what was
     reviewed in it — a server's tool descriptions are instructions to
     the agent, so a version that can change without review can change
     what the agent is told to do;
   - whether a vendor-hosted endpoint was chosen over a locally run
     copy, and why. A hosted endpoint cannot be pinned;
   - where its credentials come from, through [Secrets & Key Management]
     and never in a client configuration file;
   - which repositories or contexts load it, declared once and applied
     to every [Dev Product]'s native configuration;
   - its `external_recipients` rule ([Tool Transport]), written into
     each repository that loads it.

   The procedure itself is adopter-specific: it names that adopter's
   secret store, configuration generator and clearance policy.
9. **Load a server only where it is used.** Every server a session loads
   costs context before any work starts: its tool names and its own
   instructions, even when the tool definitions are fetched on demand.
   - A server MUST be assigned to the narrowest scope that covers its
     use: the repositories or folders that need it. Assigning it to
     every session needs a recorded reason, such as a skill that calls
     it from any directory.
   - Every server in a [Dev Product]'s native configuration MUST come
     from the assignment. One added by hand is drift: nothing records
     why it is there, and no check can question its scope.
   - Tool definitions SHOULD load on demand where the Dev Product
     supports it. A server that loads its tools up front needs a
     recorded reason.
   - Narrowing the scope MUST NOT widen a credential. A server with a
     separate credential per Dev Product stays out of a project file
     that other Dev Products also read.
   - An adopter SHOULD record where each server is actually called, and
     review one that loads everywhere but is used in one place or none.

   The total is measured under
   [agent-skills](../03-agent-skills/agent-skills.md) requirement 11.

## Conformance

- Verify agent instructions name both duties:
  `rg -n "Two duties|expose" 04-standards/04-mcp/README.md`
- Verify skills and standing instructions prioritize MCP tool calls
  for semantic retrieval **and** do not treat a skill-wrapped shell
  recipe as the factory `git` / `graph-query` / `working-memory`
  surface.
- Review scripts for redundant API/DB wrappers when an MCP server
  already covers the surface.
- Compare the servers in each Dev Product's native configuration with the
  assignment. Any server missing from the assignment fails requirement 9.
- Recall probe after ingest: "where should an MCP server be registered"
  MUST answer the narrowest scope that uses it, not every session.

## Related

- [../../AGENTS.md](../../AGENTS.md) — points to this standard for MCP-first behavior.
- [../00-standards-meta/standards-meta.md](../00-standards-meta/standards-meta.md)
- [agent-skills](../03-agent-skills/agent-skills.md) — designation test.
- [Tool Transport] — capability contract this standard routes through.

<!-- component-links (generated by check-component-links.py --write-defs) -->
[Tool Transport]: ../../01-architecture/02-components/tool-transport.md
[Secrets & Key Management]: ../../01-architecture/02-components/secrets-key-management.md
[Dev Product]: ../../01-architecture/02-components/dev-product.md

---
doc_kind: draft-note
scope: eposforge-pattern
maturity: draft
source_of_truth: no
catalog: open
---

# Product datastores (draft, open catalog)

This note is not a standard and not a catalog of allowed technologies.
It records stores that have been examined. A store that is not named
here has not been rejected. Recommending the record-file graph or
Postgres because they are the only stores written here is a mistake.
Add a store to the examined section only after it has been investigated
for a stated job. More stores are expected.

Recall, and any agent choosing a store, must keep that rule. Naming a
store from this note without saying the catalog is open is a wrong
answer.

## Status of this note

Judgment lives here until more than one product has used it. It can
become a standard only when that standard's first requirement is that
the catalog stays open.

A skill is not the home of this judgment. A skill points at this note,
refuses a dataset that fails the filter, and guides the record files.
The idea register is a different procedure and is the wrong home for
product records.

## Becoming a standard

The gate is a second adopting product with a dataset written in the
record-file shape by an agent following the skill. A single product's
first dataset is the first use and does not open the gate. The Graph
Review directory reader is not a gate: the files are the store before
the viewer can read them.

When the gate is met, adopt a standard under `04-standards/` using
`04-standards/00-standards-meta/standards-meta.md`: the next numbered
folder, `doc_kind: standard`, `source_of_truth: yes`, and the required
sections (`Status`, `Scope`, `Normative requirements`, `Conformance`,
`Related`). Its first normative requirement is that the catalog stays
open. Recommending a store only because it is named is non-conformant.
Stores are added to the examined list only after they have been
investigated for a stated job.

The same change retires this draft. The standard records that it
supersedes `docs/product-datastore-draft.md`. This draft records
`superseded-by` and points at the standard. The skill's pointer moves
from this draft to the standard. The examined stores stay an open list
inside the standard.

## Examined so far

### Record files, one record per file

Examined for data that is low-write, relational, under a few thousand
records, edited by one person or one agent at a time, and consumed
first by agents and by the Graph Review viewer.

- The store is one file per record. The record holds its outgoing
  relationships, one per line. A vocabulary file next to the records
  names the allowed node types and edge types.
- One JSON document for the whole dataset was examined and rejected.
  It gives up per-record history and turns every simultaneous edit
  into a conflict. The viewer's node and edge schema can still be the
  schema of each record.
- There is no second exported copy for the viewer. Graph Review does
  not yet read a directory of records. It reads one snapshot, or
  backlog and idea markdown. One directory reader in the viewer,
  shared by later products, is the missing piece. Until that reader
  exists, the files are the store and the viewer does not show them.
- Stored files do not contain layout coordinates.
- One graph per owner. A customer's graph stays with that customer.
  Restricted records stay in their own graph.
- Change history is git history, or the per-file version history of
  the tenant that holds the files.

### Postgres

Examined for an immutable ledger and for access control. Those rows
stay in Postgres. The viewer may read them live. A saved export of
the ledger would be a second copy.

## Not examined

SQLite, other graph databases, spreadsheets, and document databases
have not been investigated as product stores. Absence from this note
is not a decision against them.

## Other graphs this note does not use

The factory spec graph, the code-structure graph, and working memory
answer different questions. Product records do not go into them.

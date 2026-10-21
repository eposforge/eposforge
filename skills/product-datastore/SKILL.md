---
name: product-datastore
description: >-
  Choose or structure a product datastore before creating product data tables,
  record directories, or storage schemas. Points at the open-catalog judgment in
  docs/product-datastore-draft.md so an agent evaluates the job before picking a
  store, keeps the catalog open, and applies the examined shapes without
  copying the rules here. Use when an agent is about to "choose a datastore",
  "create a product datastore", "pick a database for product records", "store
  product records", "convert a catalog to record files", "add a record-file
  dataset", or "decide where product data lives".
---

Runs when an agent is about to create or choose a product datastore. This
skill does not hold the datastore rules or the list of examined stores; it
points at the canonical draft note so the judgment stays in one place and
moves cleanly when that note graduates to a standard.

Designation ([Standard 03](../../04-standards/03-agent-skills/agent-skills.md),
requirement 4): **skill**. Choosing or structuring a datastore is a design and
refusal gate before storage work begins, not a verb on a system of record.

## Source of judgment

Read [`docs/product-datastore-draft.md`](../../docs/product-datastore-draft.md)
(at `${EPOSFORGE_HOME}/docs/product-datastore-draft.md` when invoked outside
the framework clone) before proposing, scaffolding, or converting a product
datastore. When that draft is superseded by an adopted standard under
`04-standards/`, follow the `superseded-by` pointer at the top of the draft.

Do not copy the draft's rules into product instruction files or treat its
examined stores as a closed allowlist.

## Workflow

1. **Read the draft.** Open
   [`docs/product-datastore-draft.md`](../../docs/product-datastore-draft.md)
   and read it in full before proposing or building storage.
2. **Evaluate the job against the draft.** State the job using the criteria in
   `docs/product-datastore-draft.md` before naming a store.
3. **Follow the draft's open-catalog and shape judgment.** Apply the
   open-catalog warning and the sections in
   `docs/product-datastore-draft.md` (`Examined stores`, `Record files`, and
   `Not examined here`).
4. **Check the graduation section.** Check `docs/product-datastore-draft.md` §
   Becoming a standard to see whether this dataset opens the graduation gate,
   and flag it to the operator when it does.

## Consume and install

Canonical skill path: `skills/product-datastore/SKILL.md`, with thin wrapper
`.github/skills/product-datastore/SKILL.md`. Project into CLI surfaces via
`skills/INSTALL.md` / `skills/install.sh`.

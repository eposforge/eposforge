# Changelog

## 2026-12-26

- Edges the note and entries support are now written and reported, instead of
  proposed and written only once accepted. Asking remains for `supersedes`. The
  old rule had no recorded reason. Operator decision.
- The edge eval case now requires the backlog edge to be written.
- Tested: all 13 cases pass once each. No case covers asking before
  `supersedes`.

## 2026-12-24

- SKILL.md shortened by nearly half: rules stated once, the worked example and
  repeated steps removed. No intended change in behavior.
- Two eval cases added (create the file after a yes; a note too vague for a
  story), and `scripts/build-evals.py`, which turns `evals/evals.json` into a
  suite `claude plugin eval` can run.
- Tested: all 13 cases pass once each on the final text, and the vague-note case
  3 of 3. An earlier draft without the vague-note and Area lines passed the
  other 12 cases three times each, as the long version did.

## 2026-10-09

- Initial skill. Generalized from an earlier single-domain draft: the Area
  vocabulary now comes from each repo's ideas-file header, and IDs are
  `<PREFIX>-IDEA-NNN` using the repo's backlog prefix.
- Register location fixed at `.eposforge/ideas/ideas.md`, beside the backlog.
- Workflows: capture (split, duplicate check including rejected entries,
  next ID, sparse fill, append), promote (ordinary backlog item, then
  `promoted → ID` and a `promoted-to` edge), reject (with a reason), edit.
- Typed **Edges** field with a closed vocabulary replaces a free-text Related
  field: symmetric edges written on both nodes, directed edges on the source
  only, no written inverses, dangling-edge check on add and edit.
- "Analyzing the register" section: clusters, prerequisite chains, conflicts,
  and what a backlog item would serve.
- Evals and trigger cases.

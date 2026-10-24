# Ideas register — eposforge

Notional product ideas for this repo: not yet decided, kept as food for future
development. **This is not the backlog.** Nothing here has effort, priority or
a commitment. An idea becomes work only by promotion, which writes an ordinary
backlog item and marks the idea `promoted → <ID>`. Rejected and promoted
entries stay in this file.

- **ID prefix:** `EF-IDEA-NNN` (from `.eposforge/backlog/config.toml`)
- **Area vocabulary:** `backlog` | `ideas` | `portfolio` | `skills` | `standards` | `other`
- **Serves:** goals in `00-vision/00-vision.md`
- **Edge vocabulary:** depends-on, part-of, enables, overlaps (symmetric),
  conflicts-with (symmetric), alternative-to (symmetric), supersedes,
  promoted-to
- **Review:** with the slated backlog's re-evaluate dates, or when a new batch
  of ideas arrives.

Entries follow, newest at the end.

---

## EF-IDEA-001: Rank next work by expected net value

**Story**
As an operator with more backlog items and ideas than time, I want each
candidate scored by its expected net value — with my time counted as a cost,
and a cheap check before an expensive commitment — so that I choose the next
build, project or money move on what it is likely to return, not on whatever
is loudest.

**Area**
portfolio (backlog, ideas)

**Phase** (a guess, not a priority)
explore

**Status**
idea

**Source**
A reference guide to standard decision-analysis methods (decision trees and
expected value, value of information, real options, stage gates), 2026-10-23;
operator chat, 2026-10-24.

**Serves**
Product Engine (pillar 3): choosing which products and capabilities the
factory builds next.

**Acceptance criteria** (optional until clearer)
- [ ] TBD

**Notes / context**
The method, in its everyday form:

- **Count time as a cost.** Net value = expected payoff − hours × the value of
  an hour − direct costs. Use one hour value across the whole set so unlike
  candidates compare. The right value is what an hour actually leaves after
  tax, job costs and unpaid overhead, not the billed rate; the two can differ
  by half.
- **Check cheaply before committing.** Compare "decide now" with "run a cheap
  check, then decide". The check is worth doing only when it improves the
  expected outcome by more than it costs. Making the check cheaper is often
  the biggest lever: in a worked household example, a manual sorting step lost
  money, and the same step done by scanner instead came out well ahead.
- **Stage gates with a kill point.** Each stage states in advance what result
  continues, pivots or stops the work. Being able to stop is part of the value.
- **Rank by net value, or net value per constrained hour.** "Do nothing" is
  always one of the candidates.

Meant to work across every register the operator keeps: backlog items, product
ideas registers, and household money ideas. The backlog has no priority axis
today: `ready.sh` sorts by effort and ID, and "build this next" is a
hand-written note. Rough figures are enough; the point is that hours are
counted, and that the numbers are redone after each check.

**Open questions**
- Where do the payoff, hours and probability estimates live — new optional
  fields on items, or a separate scoring file per register?
- Computed by a script (deterministic, from the recorded estimates) or by the
  portfolio-review pass?
- Does it apply to substrate work, whose payoff is the factory staying
  trustworthy rather than cash?

**Edges**
- overlaps: EF-083 — that item adds an importance axis to portfolio review; expected net value is one candidate design for it

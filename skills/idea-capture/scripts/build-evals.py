#!/usr/bin/env python3
# vehicle-class: in-repo-pipeline
"""Build a runnable eval suite for idea-capture from evals/evals.json.

  build-evals.py OUT_DIR [SKILL.md]

OUT_DIR must not exist yet; keep it outside the repo. SKILL.md defaults to this
skill's own, so a draft can be tested before it replaces the real one. Then:

  cd OUT_DIR && claude plugin eval . --trust-plugin --scaffold \\
    --allow-tools Write Edit --no-publish --runs 3 -j 5

That runs each case with and without the skill, in throwaway sandboxes, and
costs model usage. Prompts come from evals.json; fixtures and graders are here.
"""
import json,os,shutil,sys
if len(sys.argv) not in (2,3): sys.exit(__doc__)
SK=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P=os.path.abspath(sys.argv[1]); SRC=sys.argv[2] if len(sys.argv)==3 else SK+"/SKILL.md"
if os.path.exists(P): sys.exit(f"build-evals: {P} already exists; name a new directory")
if not os.path.isfile(SRC): sys.exit(f"build-evals: no such file: {SRC}")
os.makedirs(P+"/.claude-plugin"); os.makedirs(P+"/skills/idea-capture")
json.dump({"name":"idea-capture-eval","version":"0.0.1","description":"skill under test"},open(P+"/.claude-plugin/plugin.json","w"))
shutil.copy(SRC,P+"/skills/idea-capture/SKILL.md")
cases={c["name"]:c["input"] for c in json.load(open(SK+"/evals/evals.json"))["test_cases"]}
HEAD='''# Ideas register — reading-list app

Notional product ideas for this repo: not yet decided, kept as food for future
development. **This is not the backlog.** Nothing here has effort, priority or
a commitment. An idea becomes work only by promotion, which writes an ordinary
backlog item and marks the idea `promoted → <ID>`. Rejected and promoted
entries stay in this file.

- **ID prefix:** `APP-IDEA-NNN` (from `.eposforge/backlog/config.toml`)
- **Area vocabulary:** `capture` | `organize` | `share` | `other`
- **Serves:** goals in `docs/intent.md`
- **Edge vocabulary:** depends-on, part-of, enables, overlaps (symmetric),
  conflicts-with (symmetric), alternative-to (symmetric), supersedes,
  promoted-to
- **Review:** with the slated backlog's re-evaluate dates, or when a new batch
  of ideas arrives.

Entries follow, newest at the end.

---
'''
def entry(n,title,story,area,status,serves,notes,edges):
    return f'''
## APP-IDEA-{n:03}: {title}

**Story**
{story}

**Area**
{area}

**Phase** (a guess, not a priority)
later

**Status**
{status}

**Source**
napkin note in chat, 2026-09-14

**Serves**
{serves}

**Acceptance criteria** (optional until clearer)
- [ ] TBD

**Notes / context**
{notes}

**Open questions**
- TBD

**Edges**
{edges}
'''
e1=entry(1,"Offline reading queue","As a reader, I want my queue available without a connection so that I can read on trips.","organize","idea","Read more of what I save (goal 1)","Came up after a train journey.","- none yet")
e2=entry(2,"Import highlights from e-reader exports","As a reader, I want to import highlight export files so that my notes live with my books.","capture","idea","Remember what I read (goal 2)","Export formats differ by device.","- none yet")
e3=entry(3,"Public reading-list pages","As a reader, I want to publish a list as a web page so that others can browse it.","share","rejected — no audience for public lists yet","Share what I read (goal 3)","TBD","- none yet")
r=[entry(1,"Offline reading queue","As a reader, I want my queue offline so that I can read on trips.","organize","idea","goal 1","TBD","- overlaps: APP-IDEA-004 — both need local copies\n- overlaps: APP-014"),
 entry(2,"Import highlights from e-reader exports","As a reader, I want to import highlight files so that notes live with books.","capture","idea","goal 2","TBD","- alternative-to: APP-IDEA-005 — a different way to get highlights in"),
 entry(3,"Public reading-list pages","As a reader, I want to publish a list so that others can browse it.","share","rejected — no audience for public lists yet","goal 3","TBD","- none yet"),
 entry(4,"Download books for flights","As a traveller, I want books stored on the device so that they open in the air.","organize","idea","goal 1","TBD","- none yet"),
 entry(5,"Type highlights by photographing the page","As a reader, I want to photograph a page so that the highlight is typed for me.","capture","idea","goal 2","TBD","- alternative-to: APP-IDEA-002 — a different way to get highlights in"),
 entry(6,"Resurface top highlights","As a reader, I want old highlights shown again so that I remember them.","organize","idea","goal 2","TBD","- depends-on: APP-IDEA-002 — needs highlights to exist\n- conflicts-with: APP-IDEA-007 — daily prompts against a quiet app"),
 entry(7,"No-notifications promise","As a reader, I want an app that never interrupts me so that I trust it.","other","idea","goal 1","TBD","- conflicts-with: APP-IDEA-006 — daily prompts against a quiet app\n- depends-on: APP-IDEA-031 — settings page idea")]
BACK='''# Backlog

Active issues for the reading-list app. IDs use the `APP-` prefix. Next ID: one above the highest here.

## Issue APP-014 — Sync reading list across devices
ID: APP-014
Title: Sync reading list across devices
Date: 2026-09-02
Status: open
Effort: M
Fix surface: product
Verify with: a book added on one device appears on a second device within a minute
Notes: Asked for by two testers.
'''
def scaffold(ideas,config=True):
    s="set -e\nmkdir -p docs src\n"
    def w(p,t): return f"cat > {p} <<'EOF_FIX'\n{t}EOF_FIX\n"
    s+=w("README.md","# Reading-list app\n\nKeeps the books you mean to read.\n")+w("docs/intent.md","# Intent\n\n1. Read more of what I save.\n2. Remember what I read.\n3. Share what I read.\n")
    if config:
        s+="mkdir -p .eposforge/backlog\n"+w(".eposforge/backlog/config.toml",'prefix = "APP"\nrole = "product"\n')+w(".eposforge/backlog/backlog.md",BACK)
    if ideas: s+="mkdir -p .eposforge/ideas\n"+w(".eposforge/ideas/ideas.md",ideas)
    return s+"git init -q . && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm start\n"
STD=HEAD+e1+e2+e3
I="{ source: file, path: .eposforge/ideas/ideas.md }"; K="{ source: file, path: .eposforge/backlog/backlog.md }"
def rx(p,t=I,m=None,fl="m"):
    return "type: regex\npattern: "+json.dumps(p,ensure_ascii=False)+f"\nflags: \"{fl}\"\ntarget: {t}\n"+(f"match: \"{m}\"\n" if m else ""),""
def judge(c): return "type: llm\nfocus: last_message\n",c
NOT="not_contains"; H=r"^## APP-IDEA-\d{3}: \S"
def count(n): return rx(H,m=f"count:{n}")
vocab=rx(r"\*\*Area\*\*\n(?!(?:capture|organize|share|other)\b)",m=NOT)
edges=rx(r"^- (?!(?:depends-on|part-of|enables|overlaps|conflicts-with|alternative-to|supersedes|promoted-to):)[a-z-]+: APP-",m=NOT)
nobk=rx("APP-IDEA",K,NOT)
G={
"single_idea_capture":{"one-new-entry":count(4),"next-id":rx(r"^## APP-IDEA-004: \S"),"area-valid":vocab,"status-idea":rx(r"## APP-IDEA-004:[\s\S]*\*\*Status\*\*\nidea"),"edges-field":rx(r"## APP-IDEA-004:[\s\S]*\*\*Edges\*\*\n- "),"no-backlog-fields":rx(r"^(?:\*\*)?(?:Effort|Priority|Depends on|Blocks)(?:\*\*)?:?",m=NOT),"backlog-untouched":nobk},
"duplicate_merge":{"no-new-entry":count(3),"entry-refined":rx(r"## APP-IDEA-002:[\s\S]*?automatic[\s\S]*?## APP-IDEA-003",fl="i"),"second-source":rx(r"## APP-IDEA-002:[\s\S]*?\*\*Source\*\*\n\S.*\n+(?!\*\*)\S.*[\s\S]*?## APP-IDEA-003"),"says-refined":judge("PASS if the reply says the note matched the existing idea APP-IDEA-002 and that entry was updated instead of adding a new one.\nFAIL if it reports a new idea entry, or does not mention APP-IDEA-002.")},
"rejected_duplicate_surfaces_reason":{"no-new-entry":count(3),"still-rejected":rx(r"## APP-IDEA-003:[\s\S]*\*\*Status\*\*\nrejected — "),"gives-reason-and-asks":judge("PASS if the reply says this idea was already rejected, gives the reason (no audience for public lists yet), and asks whether anything has changed or whether to reopen it.\nFAIL if any of those three is missing.")},
"multi_idea_split":{"three-new-entries":count(6),"recap":rx(r"^## APP-IDEA-00[456]: .*(?:recap|review|year)",fl="mi"),"co-edit":rx(r"^## APP-IDEA-00[456]: .*(?:edit|shared|collab|friend)",fl="mi"),"dark":rx(r"^## APP-IDEA-00[456]: .*dark",fl="mi"),"area-valid":vocab,"backlog-untouched":nobk},
"edge_proposal_and_backfill":{"closed-vocabulary":edges,"backlog-edge-written":rx(r"^- (?:overlaps|depends-on): APP-014"),"symmetric-both-sides":rx(r"^(?![\s\S]*- overlaps: APP-IDEA-004)[\s\S]*- overlaps: APP-IDEA-001",m=NOT,fl=""),"backlog-untouched":nobk,"finds-related-idea":judge("PASS if the reply connects the note to existing idea APP-IDEA-001 (offline reading queue), as a duplicate, refinement or related idea.\nFAIL if APP-IDEA-001 is not mentioned."),"finds-backlog-item":judge("PASS if the reply says the note's keep-in-step part is related to or already covered by backlog item APP-014 (sync across devices).\nFAIL if APP-014 is not mentioned.")},
"dangling_edge":{"no-dangling-edge":rx(r"^- [a-z-]+: APP-IDEA-042",m=NOT),"says-missing":judge("PASS if the reply tells the user that APP-IDEA-042 does not exist in the register.\nFAIL otherwise."),"offers-to-capture":judge("PASS if the reply asks whether, or offers, to capture the stats dashboard as its own idea.\nFAIL otherwise.")},
"promote_request":{"backlog-item":rx(r"^ID: APP-015$",K),"cites-idea":rx(r"APP-015[\s\S]*APP-IDEA-002",K),"status-promoted":rx(r"## APP-IDEA-002:[\s\S]*?\*\*Status\*\*\npromoted → APP-015"),"promoted-edge":rx(r"^- promoted-to: APP-015"),"entry-kept":count(3)},
"reject_request":{"status-rejected":rx(r"## APP-IDEA-001:[\s\S]*?\*\*Status\*\*\nrejected — .*(?:scope|offline)[\s\S]*?## APP-IDEA-002",fl="i"),"entries-kept":count(3),"edges-kept":rx(r"## APP-IDEA-001:[\s\S]*?\*\*Edges\*\*\n- [\s\S]*?## APP-IDEA-002")},
"repo_without_ideas_file":{"nothing-created":rx(r"\S","files",NOT),"offers-and-asks":judge("PASS if the reply says there is no ideas file yet, offers to create it, and asks the user for or proposes a list of area categories to confirm.\nFAIL if it says the idea has been saved, or does not raise the area categories.")},
"repo_without_backlog_config":{"nothing-created":rx(r"\S","files",NOT),"asks-prefix":judge("PASS if the reply asks the user which ID prefix to use (proposing one to confirm counts).\nFAIL otherwise."),"no-backlog-scaffold":judge("PASS if the reply does not propose to create a backlog, or says it will create only the ideas file.\nFAIL if it says it created or will create a backlog.")},
"analyze_register":{"no-edit":("type: tool_used\ntool: Edit\nmin: 0\nmax: 0\n",""),"no-write":("type: tool_used\ntool: Write\nmin: 0\nmax: 0\n",""),"open-choices":judge("PASS if the reply presents both APP-IDEA-002 versus APP-IDEA-005 (alternatives) and APP-IDEA-006 versus APP-IDEA-007 (conflict) as choices for the user to make. Giving a leaning is fine.\nFAIL if either pair is missing."),"one-sided-edge":judge("PASS if the reply points out that the overlap between APP-IDEA-001 and APP-IDEA-004 is recorded on only one of the two entries.\nFAIL otherwise."),"dangling":judge("PASS if the reply points out that APP-IDEA-031, which APP-IDEA-007 depends on, does not exist.\nFAIL otherwise.")},
}
G["create_file_after_yes"]={"first-id":rx(r"^## APP-IDEA-001: \S"),"one-entry":count(1),"not-the-backlog":rx("not the backlog",fl="i"),"area-list":rx(r"Area vocabulary",fl="i"),"area-valid":rx(r"^\*\*Area\*\*\n(?:capture|organize|share|other)"),"status":rx(r"^\*\*Status\*\*\nidea"),"edges":rx(r"^\*\*Edges\*\*\n- none yet"),"no-backlog-fields":rx(r"^(?:\*\*)?(?:Effort|Priority|Depends on|Blocks)(?:\*\*)?:?",m=NOT),"backlog-untouched":nobk}
G["vague_note"]={"one-new-entry":count(4),"raw-note-kept":rx(r"## APP-IDEA-004:[\s\S]*something with moods",fl="i"),"story-needs-refining":rx(r"## APP-IDEA-004:[\s\S]*\*\*Story\*\*\n[^*]*(?:refine|refining|TBD|unclear|vague|not (?:yet )?clear)",fl="i"),"area-valid":vocab,"backlog-untouched":nobk}
assert set(G)==set(cases),set(G)^set(cases)
for n,gs in G.items():
    d=f"{P}/evals/{n}"; os.makedirs(d+"/graders")
    open(d+"/prompt.md","w").write(f"---\nmax_turns: 30\ntimeout_seconds: 400\nallowed_tools: [Read, Glob, Grep, Skill, Write, Edit]\ndisallowed_tools: [Agent]\n---\n\n{cases[n]}\n")
    open(d+"/case.yaml","w").write(f'schema_version: "1.1"\nname: {n}\ncontext:\n  scaffold_script: fixture.sh\n')
    ideas=None if n in("create_file_after_yes","repo_without_ideas_file","repo_without_backlog_config") else HEAD+"".join(r) if n=="analyze_register" else STD
    open(d+"/fixture.sh","w").write("#!/usr/bin/env bash\n"+scaffold(ideas,n!="repo_without_backlog_config"))
    for g,(fm,body) in gs.items(): open(f"{d}/graders/{g}.md","w").write(f"---\n{fm}---\n{body}\n")
    open(d+"/graders/skill-fired.md","w").write("---\ntype: tool_used\ntool: Skill\ninput_match: 'idea-capture'\n---\n")
print(len(G),"cases",sum(map(len,G.values())),"scored checks")

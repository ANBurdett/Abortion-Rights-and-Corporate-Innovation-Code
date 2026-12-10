# /full-review — Complete Paper Review

Spawns econometrician and salesman agents in parallel for a full pre-submission review.

## Instructions

Read these files in full before doing anything:
1. `.claude/skills/identification_strategy.md`
2. `.claude/skills/theory_notes.md`
3. `.claude/skills/data_construction.md`
4. `bibliography.md`
5. `CLAUDE.md`

Then spawn TWO agents in parallel:

**Agent 1 — Econometrician** (`.claude/agents/econometrician.md`):
> "Run a full identification audit. Work through the complete checklist in your instructions. Rank weaknesses by severity. End with: what is the single most important fix before submission?"

**Agent 2 — Salesman** (`.claude/agents/salesman.md`):
> "Audit contribution and positioning. Is this paper differentiated enough from its 5 close priors? Does the framing work for JF/JFE? Draft the gap sentence and the 5-paragraph intro structure. End with: what is the single most important reframing?"

## Output format

Produce a combined report:

---
### METHODS REVIEW (Econometrician)
[Agent 1 output]

---
### POSITIONING REVIEW (Salesman)
[Agent 2 output]

---
### COMBINED PRIORITY LIST
Top 3 actions before this paper goes anywhere — one from methods, one from positioning, one that affects both.

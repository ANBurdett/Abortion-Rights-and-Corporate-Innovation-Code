# /check-identification — Full Identification Audit

Spawns the econometrician agent for a referee-style identification review.

## Instructions

Read these files in full before doing anything:
1. `.claude/skills/identification_strategy.md`
2. `.claude/skills/theory_notes.md`
3. `.claude/skills/data_construction.md`
4. `CLAUDE.md`

Then spawn the econometrician agent (`.claude/agents/econometrician.md`) with this task:

> "Run a full identification audit of this paper using the checklist in your instructions. Work through every threat in `identification_strategy.md`. For each, assess how well it is currently addressed given the data and code on disk. Then verify that the empirical specifications in `identification_strategy.md` map tightly onto hypotheses H1–H5 in `theory_notes.md`.
>
> Produce output in exactly this structure:
> 1. Overall assessment (3 sentences)
> 2. Strengths — what is already solid
> 3. Weaknesses — ranked by severity; what a JF referee hits hardest
> 4. Recommended actions — specific, reference actual files and variable names
> 5. Priority — the single most important fix before sending to co-author"

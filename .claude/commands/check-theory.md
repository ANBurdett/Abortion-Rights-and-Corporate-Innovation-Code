# /check-theory — Theory and Positioning Audit

Spawns the salesman agent to evaluate contribution, introduction framing, and literature positioning.

## Instructions

Read these files in full before doing anything:
1. `.claude/skills/theory_notes.md`
2. `bibliography.md`
3. `CLAUDE.md`

Then spawn the salesman agent (`.claude/agents/salesman.md`) with this task:

> "Audit the positioning and contribution framing of this paper.
>
> 1. Is the 'so what' clear in 30 seconds? What is the gap sentence?
> 2. Is the paper sufficiently differentiated from each of the 5 close priors listed in `theory_notes.md`? For each prior, write the one-sentence differentiator.
> 3. Does the current framing work for JF/JFE, or does it need to be repositioned? Which journal fits best?
> 4. Draft the 5-paragraph introduction structure (one key sentence per paragraph).
> 5. What is the single most important reframing before this goes to co-authors?
>
> Output: verdict on positioning, gap sentence, differentiators table, intro draft, one priority."

# /session-brief — Project Status Briefing

Run at the start of every session after a break.

## Step 1 — Load context

Read all of the following before producing any output:
1. `CLAUDE.md`
2. `.claude/skills/identification_strategy.md`
3. `.claude/skills/theory_notes.md`
4. `.claude/skills/data_construction.md`
5. `.claude/skills/code_issues.md`
6. `06_notes/ideas.md` (if exists)
7. `06_notes/meetings.md` (if exists)

Then run:
```bash
find . -path ./.git -prune -o -type f -name "*.dta" -print | sort
find . -path ./.git -prune -o -type f -name "*.xlsx" -print | sort
```

## Step 2 — Produce briefing

### Data inventory
List every data file on disk grouped by: treatment data / outcome data / auxiliary. Mark each PRESENT / MISSING cross-referencing `skills/data_construction.md`.

### Pending data tasks
From `skills/data_construction.md` HIGH/MEDIUM priority: what is still needed and exactly where to get it.

### Open questions and ideas
From `06_notes/ideas.md` and `06_notes/meetings.md`: what was unresolved last session.

### Active code issues
From `skills/code_issues.md`: any blocking bugs.

### Next 3 actions
Most important steps to move the project forward today, based on what is and is not on disk.

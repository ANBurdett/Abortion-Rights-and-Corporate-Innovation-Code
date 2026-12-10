# /end-session — Session Log

Run at the end of every working session. Updates project notes with what happened.

## Instructions

Review the current conversation and extract:

1. **Decisions made** — anything confirmed, ruled out, or agreed on
2. **New ideas** — methodological ideas, robustness checks to try, analysis angles
3. **Open questions** — unresolved issues that need follow-up
4. **Data/code progress** — any files downloaded, code written, data assembled
5. **CLAUDE.md status updates** — any checklist items that moved from `[ ]` to `[x]`

Then write a dated entry to the appropriate notes files:

**Append to `06_notes/meetings.md`:**
```markdown
## YYYY-MM-DD
### Decisions
- [decision 1]
- [decision 2]

### Progress
- [what moved forward]
```

**Append to `06_notes/ideas.md`** (only if new ideas came up):
```markdown
## YYYY-MM-DD
- [idea or robustness check to try]
- [open question to resolve]
```

**If any CLAUDE.md checklist items were completed**, update them from `[ ]` to `[x]` in `CLAUDE.md`.

## Format rules
- Dated entries only — always include the date
- Factual and concise — no narrative, just bullet points
- 5–10 lines total per session — not a transcript, just the key points
- If nothing noteworthy happened, write one line: "Working session — no new decisions."

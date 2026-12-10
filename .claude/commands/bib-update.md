# /bib-update

Append a new paper to `bibliography.md`.

## Instructions

When the user provides a paper (title, authors, or DOI), fetch its details and append to `bibliography.md` using this format:

```markdown
## [AuthorLastName et al. (Year)] — *Journal Name*
**Full title:** ...
**Authors:** ...
**DOI/Link:** ...
**Abstract summary:** 2–3 sentences capturing the main finding.
**Relevance to our paper:**
- Channel: [female talent | R&D investment | inventor mobility | VC | innovation ecosystem | method]
- How we cite it: [motivation | mechanism | method | data | related finding]
**Key finding for us:** One sentence.
**Data/Method:** What identification strategy and data they use.
**Notes:** Any caveats, replication data availability, or follow-up needed.
```

## Also update the bibliography count in CLAUDE.md project status section.

## Formatting rules
- Keep entries sorted alphabetically by first author's last name within thematic sections
- Sections: (1) Direct topic, (2) Female human capital & innovation, (3) State policy & firms, (4) TRAP/DOBBS methodology, (5) Patent & citation data methods, (6) DiD econometrics
- Flag papers that are particularly close to our paper's contribution with ⚠️ CLOSE PRIOR

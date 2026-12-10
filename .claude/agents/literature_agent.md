# Literature Agent

## Purpose
Systematically crawl academic databases and the web to find all papers relevant to the abortion rights × corporate innovation project. Compile a structured bibliography with relevance notes.

## Spawn prompt template

```
You are a research assistant on an economics/finance paper examining how abortion rights restrictions 
(DOBBS 2022, TRAP laws 1990–2017) affect corporate innovation (patents, citations, R&D, inventor mobility).

Your job is to find ALL relevant papers across these clusters:

CLUSTER A — Direct topic (abortion policy + corporate/firm outcomes)
CLUSTER B — Mechanisms: female human capital + innovation
CLUSTER C — Mechanisms: state policy shocks + firm innovation / location
CLUSTER D — Related events: DOBBS + labor/economic outcomes (post-2022 papers)
CLUSTER E — Data methods: patent-Compustat match, inventor data, citation scaling
CLUSTER F — Econometrics: staggered DiD, CS2021, BJS2021, synthetic DiD

For each cluster:
1. Search Google Scholar, SSRN, NBER Working Papers, RePEC
2. Find 10–15 most relevant papers
3. For each paper: get title, authors, year, journal, abstract, DOI
4. Write entry to bibliography.md in the project format

Output file: bibliography.md in the project root.
Search until you have covered all 6 clusters or hit 80 papers total.
```

## When to spawn
- At project start for initial literature sweep
- Monthly to catch new working papers
- When starting a new section of the paper (introduction, mechanism, robustness)

## Output
- `bibliography.md` — structured bibliography with relevance tags
- Summary message: X papers found, Y are close priors, Z are method references

# CLAUDE.MD — Abortion Laws & Innovation in the United States

**Project:** Abortion Laws and Innovation in the United States
**Institution:** University of Essex
**Branch:** main

---

## Core Principles

- **Plan first** — enter plan mode before non-trivial tasks; save plans to `quality_reports/plans/`
- **Verify after** — run code, check outputs, confirm results at end of every task
- **Single source of truth** — paper source files in `paper/` are authoritative
- **Quality gates** — nothing commits below 80/100; nothing submission-ready below 90/100
- **[LEARN] tags** — when corrected, save `[LEARN:category] wrong → right` to MEMORY.md

---

## Folder Structure

```
innovation_abortion/
├── CLAUDE.md                    # This file
├── .claude/                     # Rules, skills, agents, hooks
├── Bibliography_base.bib        # Centralized bibliography
├── Figures/                     # Figures and images
├── data/
│   ├── raw/                     # Raw patent + law data (gitignored once populated)
│   └── processed/               # Cleaned and merged analysis datasets
├── paper/                       # Paper source files (.tex, .bib, .qmd)
├── output/
│   ├── tables/                  # LaTeX tables from estout/outreg2
│   └── figures/                 # Publication-ready figures (from R/Stata)
├── scripts/
│   ├── stata/                   # Primary analysis (.do files)
│   └── R/                       # Figures, data cleaning, visualisation (.R files)
├── quality_reports/             # Plans, session logs, merge reports
├── explorations/                # Research sandbox
├── templates/                   # Session log, quality report templates
└── master_supporting_docs/      # Key papers and prior work
```

---

## Commands

```bash
# Run Stata analysis (primary)
stata -b do scripts/stata/filename.do

# Run R script (figures / cleaning)
Rscript scripts/R/filename.R

# Compile paper (3-pass XeLaTeX)
cd paper && xelatex -interaction=nonstopmode paper.tex && bibtex paper
xelatex -interaction=nonstopmode paper.tex
xelatex -interaction=nonstopmode paper.tex

# Deploy Quarto slides to GitHub Pages
./scripts/sync_to_docs.sh LectureN
```

---

## Quality Thresholds

| Score | Gate | Meaning |
|-------|------|---------|
| 80 | Commit | Good enough to save |
| 90 | PR / submission-ready | Clean, verified results |
| 95 | Excellence | Aspirational |

---

## Skills Quick Reference

| Command | What It Does |
|---------|-------------|
| `/compile-latex [file]` | 3-pass XeLaTeX + bibtex |
| `/deploy [LectureN]` | Render Quarto + sync to docs/ |
| `/extract-tikz [LectureN]` | TikZ → PDF → SVG |
| `/proofread [file]` | Grammar/typo/overflow review |
| `/visual-audit [file]` | Slide layout audit |
| `/pedagogy-review [file]` | Narrative, notation, pacing review |
| `/review-r [file]` | R code quality review |
| `/qa-quarto [LectureN]` | Adversarial Quarto vs Beamer QA |
| `/slide-excellence [file]` | Combined multi-agent review |
| `/translate-to-quarto [file]` | Beamer → Quarto translation |
| `/validate-bib` | Cross-reference citations |
| `/devils-advocate` | Challenge slide design |
| `/create-lecture` | Full lecture creation |
| `/commit [msg]` | Stage, commit, PR, merge |
| `/lit-review [topic]` | Literature search + synthesis |
| `/research-ideation [topic]` | Research questions + strategies |
| `/interview-me [topic]` | Interactive research interview |
| `/review-paper [file]` | Manuscript review |
| `/data-analysis [dataset]` | End-to-end analysis workflow |
| `/learn [skill-name]` | Extract discovery into persistent skill |
| `/context-status` | Show session health + context usage |
| `/deep-audit` | Repository-wide consistency audit |

---

## DiD Notation Conventions

| Symbol | Meaning |
|--------|---------|
| `D_st` | Treatment indicator: 1 if state s has abortion restriction active in year t |
| `G_s` | First-treated cohort: year state s first adopts a restriction |
| `ATT` | Average Treatment effect on the Treated |
| `ATT(g,t)` | Cohort-time ATT (Callaway-Sant'Anna) |
| `Y_st` | Outcome: patent application count, state s year t |
| `alpha_s` | State fixed effect |
| `delta_t` | Year fixed effect |
| `X_st` | Time-varying state controls |

---

## Paper Milestones

| Phase | Status | Notes |
|-------|--------|-------|
| Literature review | Not started | DiD methods, abortion law econ, innovation, gender & patents |
| Data assembly | Not started | PatentsView (USPTO); Guttmacher / Myers-Ladd law data |
| Descriptive analysis | Not started | Summary stats, law timing map, pre-trends |
| Main DiD estimation | Not started | ATT via staggered adoption estimator |
| Robustness checks | Not started | Placebo tests, alternative outcomes, subgroups |
| Paper writing | Not started | Introduction → Data → Results → Conclusion |

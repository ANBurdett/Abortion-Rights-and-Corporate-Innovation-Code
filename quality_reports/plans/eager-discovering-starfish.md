# Plan: Configure Workflow for Abortion Laws & Innovation Project
**Status:** COMPLETED
**Date:** 2026-04-16
**Author:** Claude (plan mode)

---

## Context

The repository was forked from a template built for teaching lecture slides (Beamer + Quarto). This project is different: it is a **research paper** investigating the causal effect of abortion access restrictions (Dobbs 2022, earlier TRAP laws) on innovation measured by patent applications, using a difference-in-differences (DiD) strategy.

The template infrastructure (plan-first workflow, orchestrator, quality gates, memory system, R conventions, session logging) is entirely applicable. However, several files contain lecture-specific placeholders, framing, or content that need to be replaced with research-paper and econometrics-specific equivalents.

**Goal:** Adapt the existing configuration so that every session starts with accurate project context, the domain-reviewer asks the right econometric questions, and the project's notation/data/key-papers are registered in a knowledge base Claude can reference.

---

## Files to Modify

### 1. `CLAUDE.md` — Project identity + primary reference

**Changes:**
- Fill in project name: `Abortion Laws and Innovation in the United States`
- Fill in institution: `University of Essex`
- Update "Single source of truth" principle: paper `.tex`/`.qmd` is authoritative (not Beamer slides)
- Replace lecture folder structure with research paper structure (adding `data/`, `paper/`, `output/`)
- Replace Current Project State lecture table with a **Paper Milestones** table
- Keep skills table but add a "Research Paper Priority" callout so the most relevant skills are visible
- Remove/replace the Beamer environment and Quarto CSS class placeholder tables (not relevant at project start) with a brief DiD notation reference

### 2. `.claude/agents/domain-reviewer.md` — Substantive correctness reviewer

This is the most important customisation. Replace the generic 5-lens template with lenses tailored to DiD + innovation economics:

- **Lens 1: DiD Identification Assumptions** — parallel trends (testable pre-trends), no-anticipation, SUTVA, overlap/common support; check that each assumption is stated, defended, and tested
- **Lens 2: Specification & Inference** — FE structure (unit + time), SE clustering (state-level vs. state×year), controls (time-varying confounders), sample restrictions, and whether the estimator handles staggered adoption correctly (Callaway-Sant'Anna, Sun-Abraham, or TWFE + justification)
- **Lens 3: Citation Fidelity** — cross-reference claims against key papers in the abortion-law and innovation literatures; flag mis-attributions or over-stated findings
- **Lens 4: Code–Specification Alignment** — R `fixest`/`did` code matches the estimator described in the paper; clustering matches, sample restrictions match, weights match
- **Lens 5: Backward Logic** — from headline coefficient → identification → data → assumptions; check internal consistency and that robustness checks actually test the stated threat

### 3. `.claude/rules/project-knowledge-base.md` — NEW FILE

A project-specific knowledge base that Claude loads whenever working on analysis. Contains:

- **DiD notation conventions** (treatment indicator, timing variable, ATT, pre/post, treated/control)
- **Key variables** (patent application counts, law indicators by type and state-year, controls)
- **Data sources** to use (PatentsView/USPTO for patents; Guttmacher/Myers-Ladd for law data)
- **Key papers** in four literatures: (a) DiD methodology, (b) abortion law economics, (c) innovation and labour supply, (d) gender and patents
- **Known data pitfalls** for patent data (truncation bias near sample end, grant vs. application date, inventor gender imputation)
- **Law coding notes** (Dobbs as 2022 shock; TRAP laws by state and year; gestational limits; distinguish enforcement from enactment)

### 4. `.claude/rules/r-code-conventions.md` — Update for paper context

**Changes:**
- Replace Emory color palette with Essex colors (`#003C6E` navy, `#E62128` red, `#888B8D` grey)
- Update figure dimensions from Beamer (12×5 transparent) to paper-ready (7×4.5 or 6.5×4, white bg, 300 dpi)
- Add DiD-specific common pitfalls table: staggered adoption with naive TWFE, wrong SE clustering level, using `lm()` instead of `feols()` for large FE, `absorb()` vs `|` syntax
- Update "Domain Correctness" section with econometric estimator verification checklist

### 5. `.claude/rules/quality-gates.md` — Add paper tolerances

Fill in the currently blank tolerance thresholds table:

| Quantity | Tolerance | Rationale |
|----------|-----------|-----------|
| Point estimates | < 0.001 | Coefficient display to 3dp |
| Standard errors | < 0.005 | Clustering variation |
| ATT (main result) | Exact match | No reason for any difference after seed |
| Pre-trend F-statistic | Same significance | Exact p may differ slightly |
| Observation counts | Exact match | Sample restrictions must be deterministic |

Also add a **Research Paper** scoring rubric (alongside existing Quarto/Beamer/R rubrics) for paper `.tex`/`.qmd` outputs.

### 6. `quality_reports/session_logs/2026-04-16_project-setup.md` — Initial session log

Capture project goals, empirical strategy, key decisions, and open questions from this setup session.

---

## Files to Create (Directories)

The following directories should be created with `.gitkeep` placeholders:

- `data/raw/` — raw patent + law data (gitignored once populated)
- `data/processed/` — cleaned and merged analysis datasets
- `paper/` — paper source files (`.tex`, `.bib`, `.Rmd`, or `.qmd`)
- `output/tables/` — LaTeX/HTML regression tables (from `modelsummary`/`kableExtra`)
- `output/figures/` — final publication-ready figures

These should also be reflected in CLAUDE.md's folder structure section.

---

## Files NOT Changed (and why)

- `.claude/rules/orchestrator-protocol.md` — fully applicable to paper workflow
- `.claude/rules/plan-first-workflow.md` — fully applicable
- `.claude/rules/session-logging.md` — fully applicable
- `.claude/rules/replication-protocol.md` — directly relevant; only minor path references to "LectureNN" should be mentally mapped to paper sections (low priority)
- `.claude/agents/proofreader.md`, `slide-auditor.md` — useful for presentations if they arise; leave untouched
- All skills — the research-relevant ones (`/lit-review`, `/data-analysis`, `/review-r`, `/review-paper`, `/research-ideation`, `/interview-me`) are already present and applicable

---

## Memory Files to Create

In `/Users/ashleyburdett/.claude/projects/-Users-ashleyburdett-Documents-Claude-innovation-abortion/memory/`:

- `user_profile.md` — Ashley Burdett, University of Essex, research economist, DiD practitioner
- `project_context.md` — project overview, empirical strategy, key variables, current status

---

## Assumptions (User Can Override)

| Item | Assumption | Status |
|------|-----------|--------|
| Primary analysis language | R (`fixest`, `did`, `ggplot2`) | ASSUMED |
| Patent data source | PatentsView (USPTO) + KPSS | ASSUMED |
| Law data source | Guttmacher Institute + Myers/Ladd | ASSUMED |
| Paper format | LaTeX (journal submission) | ASSUMED |
| DiD estimator | Staggered adoption aware (Callaway-Sant'Anna or Sun-Abraham) | ASSUMED |
| No existing paper draft | Starting from scratch | ASSUMED |

---

## Verification

After implementation:
1. Open a new session; confirm CLAUDE.md renders correctly in context (check line count < 150)
2. Confirm `domain-reviewer` has DiD-specific lenses (read the file)
3. Confirm `project-knowledge-base.md` is path-scoped to `scripts/**` and `paper/**`
4. Confirm new directories exist with `.gitkeep`
5. Confirm session log was created in `quality_reports/session_logs/`

---
paths:
  - "Slides/**/*.tex"
  - "Quarto/**/*.qmd"
  - "scripts/**/*.R"
  - "scripts/**/*.do"
  - "paper/**"
---

# Quality Gates & Scoring Rubrics

## Thresholds

- **80/100 = Commit** -- good enough to save
- **90/100 = PR / submission-ready** -- clean, verified results
- **95/100 = Excellence** -- aspirational

## Research Paper Sections (.tex / .qmd)

| Severity | Issue | Deduction |
|----------|-------|-----------|
| Critical | Compilation failure | -100 |
| Critical | Broken citation | -15 |
| Critical | Identification assumption not stated | -20 |
| Critical | Result inconsistent with code output | -25 |
| Major | Missing pre-trend evidence | -10 |
| Major | SE clustering not stated | -10 |
| Major | Estimator not named | -8 |
| Major | Notation inconsistency | -5 |
| Major | Overfull hbox > 10pt | -5 |
| Minor | Missing robustness check reference | -3 |
| Minor | Long lines (>100 chars) | -1 (EXCEPT documented math) |

## Stata Scripts (.do)

| Severity | Issue | Deduction |
|----------|-------|-----------|
| Critical | Syntax errors / do-file aborts | -100 |
| Critical | Hardcoded absolute paths | -20 |
| Critical | `reghdfe` without `vce(cluster state)` | -20 |
| Critical | Grant date used instead of application date | -30 |
| Major | `set seed` missing before bootstrap | -10 |
| Major | Sample restriction differs from paper | -15 |
| Major | Missing `xtset` before panel commands | -10 |
| Minor | No comments on regression specification | -3 |

## R Scripts (.R)

| Severity | Issue | Deduction |
|----------|-------|-----------|
| Critical | Syntax errors | -100 |
| Critical | Hardcoded absolute paths | -20 |
| Critical | Figure data differs from Stata results | -25 |
| Major | Missing set.seed() | -10 |
| Major | Wrong figure dimensions / bg | -5 |
| Minor | No Essex colour palette | -2 |

## Quarto Slides (.qmd) / Beamer (.tex)

| Severity | Issue | Deduction |
|----------|-------|-----------|
| Critical | Compilation failure | -100 |
| Critical | Equation overflow | -20 |
| Critical | Broken citation | -15 |
| Major | Text overflow | -5 |
| Major | TikZ label overlap | -5 |
| Major | Notation inconsistency | -3 |
| Minor | Font size reduction | -1 per slide |

## Enforcement

- **Score < 80:** Block commit. List blocking issues.
- **Score < 90:** Allow commit, warn. List recommendations.
- User can override with justification.

## Quality Reports

Generated **only at merge time**. Use `templates/quality-report.md` for format.
Save to `quality_reports/merges/YYYY-MM-DD_[branch-name].md`.

## Tolerance Thresholds (Replication & Robustness)

| Quantity | Tolerance | Rationale |
|----------|-----------|-----------|
| Point estimates | < 0.001 | Coefficient displayed to 3dp in paper |
| Standard errors | < 0.005 | Clustering variation across runs |
| ATT (main result, after seed) | Exact match | No reason for any difference |
| Pre-trend F-statistic | Same significance level | Exact p may differ slightly |
| Observation counts | Exact match | Sample restrictions must be deterministic |
| Percentages / shares | < 0.001 | Display rounding only |

---
paths:
  - "**/*.R"
  - "Figures/**/*.R"
  - "scripts/R/**/*.R"
---

# R Code Standards

**Role in this project:** R is used for figures, visualisation, and data cleaning/merging. Primary econometric analysis is in Stata (see `scripts/stata/`). R figures must match Stata results exactly.

**Standard:** Senior Principal Data Engineer + PhD researcher quality

---

## 1. Reproducibility

- `set.seed()` called ONCE at top (YYYYMMDD format)
- All packages loaded at top via `library()` (not `require()`)
- All paths relative to repository root
- `dir.create(..., recursive = TRUE)` for output directories

## 2. Function Design

- `snake_case` naming, verb-noun pattern
- Roxygen-style documentation
- Default parameters, no magic numbers
- Named return values (lists or tibbles)

## 3. Domain Correctness

- Verify figure data inputs match Stata output files (same sample, same estimates)
- Event-study plots must accurately reflect cohort-time ATTs, not raw TWFE coefficients
- Log transformation: use `log(1 + count)` consistently; label axes accordingly
- Patent truncation: respect sample end restriction from Stata analysis (no additional observations)

## 4. Visual Identity — University of Essex

```r
# --- Essex institutional palette ---
essex_navy   <- "#003C6E"
essex_red    <- "#E62128"
essex_grey   <- "#888B8D"
essex_light  <- "#D9E8F5"
positive_green <- "#15803d"
negative_red   <- "#b91c1c"
neutral_grey   <- "#6B7280"
```

### Custom Theme (Publication-Ready)

```r
theme_essex <- function(base_size = 12) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title    = element_text(face = "bold", color = essex_navy, size = base_size + 1),
      plot.subtitle = element_text(color = essex_grey, size = base_size - 1),
      axis.title    = element_text(color = essex_navy),
      panel.grid.minor = element_blank(),
      legend.position  = "bottom",
      plot.caption  = element_text(color = essex_grey, size = base_size - 2)
    )
}
```

### Figure Dimensions (Journal / Paper)

```r
# Standard journal figure (single column)
ggsave(filepath, width = 6.5, height = 4.5, dpi = 300, bg = "white")

# Full-width figure (two-column layout)
ggsave(filepath, width = 7.0, height = 5.0, dpi = 300, bg = "white")

# Event-study / coefficient plot
ggsave(filepath, width = 8.0, height = 5.0, dpi = 300, bg = "white")
```

## 5. Data / RDS Pattern

**Stata outputs saved as CSV/dta; R loads these for plotting — never re-estimates.**

```r
# Load Stata output
df_results <- read_csv("output/tables/csdid_main_results.csv")

# Save intermediate R objects
saveRDS(plot_obj, file.path("output/figures", "event_study_main.rds"))
```

## 6. Common Pitfalls

| Pitfall | Impact | Prevention |
|---------|--------|------------|
| Using `log()` not `log(1+x)` on counts with zeros | Drops obs silently | Always use `log1p()` or `log(1 + x)` |
| Hardcoded absolute paths | Breaks on other machines | Use relative paths from repo root |
| Figure `bg = "white"` missing | Transparent bg in paper | Always set `bg = "white"` for paper figures |
| Plotting TWFE coefs as event study | Wrong inference | Load cohort-aggregated ATTs from csdid output |
| Mismatched sample between Stata and R | Figures don't match results | Assert `nrow()` matches expected N after joins |

## 7. Line Length & Mathematical Exceptions

**Standard:** Keep lines <= 100 characters.

**Exception:** Mathematical formulas and long formula strings may exceed 100 chars if:
1. Breaking the line harms readability
2. An inline comment explains the operation

## 8. Code Quality Checklist

```
[ ] Packages at top via library()
[ ] set.seed() once at top (if any stochastic ops)
[ ] All paths relative to repo root
[ ] Functions documented (Roxygen style)
[ ] Figures: white bg, explicit dimensions, 300 dpi
[ ] Essex colour palette used
[ ] Data loaded from Stata output (not re-estimated in R)
[ ] Comments explain WHY not WHAT
```

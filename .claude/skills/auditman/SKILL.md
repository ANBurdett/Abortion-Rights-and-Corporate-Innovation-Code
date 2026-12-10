---
name: auditman
description: AUDITMAN — three-layer audit of a table, figure or input (reproduce from raw, independent recount by a separate agent, inputs against original sources). Use whenever Manos asks to audit, check, verify or "make sure" a result, and before any table enters the paper.
---

# AUDITMAN — three-layer audit (Manos, 30 Nov 2026)

Full note: `06_notes/audit_note_three_layers.md`. A result is AUDITED only when all three
layers PASS. Never call something audited after layer 1 alone.

## Layer 1 — Reproduce from raw (you)
1. Build a sandbox in `~/abortion_build/<name>/`: copy the kept do-files/builders, point
   `00_globals.do` (`data`, `tables`, `logs`, `newm`, `flows`) and `paths.py` (`PROC_ROOT`)
   at the sandbox. Symlink inputs only. Every file the code WRITES must be a real file in the
   sandbox, never a symlink to a kept file (grep `save`, `to_stata`, `erase` first).
2. Grep the copied code for hard-coded paths to kept or other scratch folders before running.
3. Run from the folder the pipeline expects (`03_code`, not `build/`).
4. Compare the output .tex with the kept/paper .tex: byte-identical, or list every cell that differs.

## Layer 2 — Independent recount (separate agent)
1. Spawn a general-purpose agent per table. Give it: the spec in words (from main.tex, table
   notes, Table A1, builder docstrings), the input data paths, the target .tex.
2. It must NOT open `03_code/` or earlier scratch runs; kept folders read-only; writes only to
   `~/abortion_build/<name>/<table>/`; `set processors 2`, one Stata session.
3. It rebuilds the sample, checks every stated rule (treated/control shares, windows, matching,
   no firm both treated and control), re-estimates, compares every cell.
4. PASS = coefficients to 3 dp, t to 2 dp, N exact. Any mismatch → decompose to its cause.

## Layer 3 — Inputs against sources (you)
Every hand-coded or external input checked cell by cell against the primary source:
law dates (statute, effective date, injunctions; rule = first year in force, never switched off,
never enforced = untreated, in force in the source's first year = always treated, as TRAP),
treatment coding, factor files, variable definitions vs the cited paper. Record sources in a
`*_check.md` table (state, ours, source date, status, URL).

## Report to Manos
One table: item | L1 | L2 | L3 | mismatches. Short, numbers first. No changes to kept files,
paper text or zip until he agrees. Update the status table in the audit note.

## Limits
Max 4 Stata sessions x 2 cores at once (crash 23 Nov). Judge t against 1.645 / 1.96 / 2.576.

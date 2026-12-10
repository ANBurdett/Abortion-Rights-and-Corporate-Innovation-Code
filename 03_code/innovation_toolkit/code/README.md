# Rebuilding from raw

Only needed if you want to change a definition. Otherwise use `../data/`.

## Order

1. **Patent counts and value** — `b01_build_patents.do`
   KPSS `.dta` in, `patents_firmyear.dta` out. Keys on **filing year**.

2. **Truncation-free citations** — two steps
   a. run `../sql/bigquery_cites5yr.sql` in BigQuery, export CSV
   b. `merge_bq_cites5yr.py` joins to KPSS, collapses to permno x filing year
   (`build_cites5yr.py` is the local DuckDB alternative if you have the citation
   edge list offline rather than in BigQuery.)

3. **Patent value** — `build_grant_value.py` -> `grant_value_firmyear.dta`

4. **AI patents** — `build_ai_patents.py`, needs the USPTO AIPD file

5. **Technology domains** — run `../sql/bigquery_tech_classes.sql` (and
   `bigquery_green_only.sql` for climate), export CSV, then `merge_bq_tech.py`

## Paths

Every script has hard-coded absolute paths at the top. Change them first.

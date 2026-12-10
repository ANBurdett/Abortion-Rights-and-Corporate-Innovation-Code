-- =====================================================================
-- bigquery_cpc_sections.sql
-- EXHAUSTIVE technology partition: one row per US granted utility patent,
-- carrying the letter of its PRIMARY CPC section (A-H).
--
-- Why primary-only: every patent lands in exactly ONE bucket, so the
-- decomposition cannot be cherry-picked -- that is what makes it a credible
-- diagnostic ("the decline is not concentrated in one technology domain")
-- rather than a fishing expedition over hand-picked classes.
--
-- Why two columns: the 12-column bigquery_tech_classes.sql exceeded BigQuery's
-- 1 GB single-file export limit and had to be sharded to Cloud Storage. Two
-- narrow columns over ~6M rows is well under it, so this one downloads as a
-- SINGLE file -- no bucket, no wildcard URI, no sharding.
--
-- Sections:  A Human necessities   B Operations/transport   C Chemistry
--            D Textiles/paper      E Fixed constructions    F Mech. eng.
--            G Physics             H Electricity
-- (Y is a tagging layer, never a primary section -- climate comes from
--  bigquery_green_only.sql instead.)
--
-- Output: patent_number (INT), primary_section (STRING, one of A-H)
--         -> Save results as CSV -> merge_bq_tech.py
-- =====================================================================

WITH pat AS (
  SELECT
    CAST(REGEXP_EXTRACT(p.publication_number, r'^US-(\d+)-') AS INT64) AS patent_number,
    c.code   AS cpc_code,
    c.first  AS is_primary
  FROM `patents-public-data.patents.publications` p,
       UNNEST(p.cpc) c
  WHERE p.country_code = 'US'
    AND p.grant_date > 0
    AND p.kind_code IN ('A','B1','B2')
    AND REGEXP_CONTAINS(p.publication_number, r'^US-\d+-')
    AND c.code IS NOT NULL
    AND SUBSTR(c.code,1,1) BETWEEN 'A' AND 'H'   -- drop the Y tagging layer
)
SELECT
  patent_number,
  -- prefer the flagged primary code; fall back to the alphabetically first
  -- real code for the minority of patents with no `first` flag set
  COALESCE(
    ANY_VALUE(CASE WHEN is_primary THEN SUBSTR(cpc_code,1,1) END),
    MIN(SUBSTR(cpc_code,1,1))
  ) AS primary_section
FROM pat
GROUP BY patent_number
ORDER BY patent_number;

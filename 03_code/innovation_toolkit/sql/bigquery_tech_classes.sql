-- =====================================================================
-- bigquery_tech_classes.sql
-- Technology classification for every US granted utility patent:
--   green  = CPC Y02* or Y04S*  (the official "climate change mitigation
--            and adaptation technologies" tagging scheme; Y04S = smart grids)
--   sec_a..sec_h = CPC sections the patent touches (a patent can touch several)
--   primary_section = section of the patent's FIRST (primary) CPC code
--
-- Source: patents-public-data.patents.publications (same table, same filters
--         and same patent_number convention as bigquery_cites5yr.sql, so the
--         KPSS patent_num join is identical and already validated).
-- Output: patent_number (INT), green, sec_a..sec_h, primary_section, n_cpc
--         -> export as CSV, then run merge_bq_tech.py
--
-- Run in the BigQuery console (console.cloud.google.com/bigquery), free
-- Sandbox tier. Columnar scan: only publication_number, country_code,
-- grant_date, kind_code and cpc are read.
--
-- CPC sections:
--   A Human necessities        B Performing operations; transporting
--   C Chemistry; metallurgy    D Textiles; paper
--   E Fixed constructions      F Mechanical engineering; lighting; heating
--   G Physics                  H Electricity
-- =====================================================================

WITH pat AS (                                   -- one row per patent x CPC code
  SELECT
    CAST(REGEXP_EXTRACT(p.publication_number, r'^US-(\d+)-') AS INT64) AS patent_number,
    c.code  AS cpc_code,
    c.first AS is_primary
  FROM `patents-public-data.patents.publications` p,
       UNNEST(p.cpc) c
  WHERE p.country_code = 'US'
    AND p.grant_date > 0
    AND p.kind_code IN ('A','B1','B2')          -- granted utility (matches KPSS patent_num)
    AND REGEXP_CONTAINS(p.publication_number, r'^US-\d+-')
    AND c.code IS NOT NULL
)
SELECT
  patent_number,
  MAX(CASE WHEN cpc_code LIKE 'Y02%'
            OR cpc_code LIKE 'Y04S%' THEN 1 ELSE 0 END)            AS green,
  MAX(CASE WHEN cpc_code LIKE 'A%'   THEN 1 ELSE 0 END)            AS sec_a,
  MAX(CASE WHEN cpc_code LIKE 'B%'   THEN 1 ELSE 0 END)            AS sec_b,
  MAX(CASE WHEN cpc_code LIKE 'C%'   THEN 1 ELSE 0 END)            AS sec_c,
  MAX(CASE WHEN cpc_code LIKE 'D%'   THEN 1 ELSE 0 END)            AS sec_d,
  MAX(CASE WHEN cpc_code LIKE 'E%'   THEN 1 ELSE 0 END)            AS sec_e,
  MAX(CASE WHEN cpc_code LIKE 'F%'   THEN 1 ELSE 0 END)            AS sec_f,
  MAX(CASE WHEN cpc_code LIKE 'G%'   THEN 1 ELSE 0 END)            AS sec_g,
  MAX(CASE WHEN cpc_code LIKE 'H%'   THEN 1 ELSE 0 END)            AS sec_h,
  ANY_VALUE(CASE WHEN is_primary THEN SUBSTR(cpc_code,1,1) END)    AS primary_section,
  COUNT(DISTINCT cpc_code)                                         AS n_cpc
FROM pat
GROUP BY patent_number
ORDER BY patent_number;

-- =====================================================================
-- bigquery_green_only.sql
-- SMALL variant of bigquery_tech_classes.sql: returns ONLY the patents
-- that carry a climate-mitigation CPC tag (Y02* or Y04S*), so the result
-- is a few hundred thousand rows instead of ~6 million and downloads as a
-- single file -- no Cloud Storage bucket, no sharding.
--
-- Everything not returned here is green = 0 by construction; merge_bq_tech.py
-- already fills unmatched KPSS patents with zero.
--
-- Output: patent_number (INT), green (always 1)
--         -> Save results (CSV / Google Drive) -> merge_bq_tech.py
--
-- Use bigquery_tech_classes.sql instead if you later want the CPC section
-- breakdown (A-H) as well; that one needs the sharded GCS export.
-- =====================================================================

SELECT DISTINCT
  CAST(REGEXP_EXTRACT(p.publication_number, r'^US-(\d+)-') AS INT64) AS patent_number,
  1 AS green
FROM `patents-public-data.patents.publications` p,
     UNNEST(p.cpc) c
WHERE p.country_code = 'US'
  AND p.grant_date > 0
  AND p.kind_code IN ('A','B1','B2')
  AND REGEXP_CONTAINS(p.publication_number, r'^US-\d+-')
  AND (c.code LIKE 'Y02%' OR c.code LIKE 'Y04S%')
ORDER BY patent_number;

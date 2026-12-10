-- =====================================================================
-- bigquery_cites5yr.sql
-- Truncation-free forward citations: for every US granted patent, count
-- the citations it RECEIVED within 5 years of its grant date.
-- Source: patents-public-data.patents.publications (Google Patents, current).
-- Output: patent_number (INT), cites5yr (INT).  Export to CSV.
-- Then merged locally to permno via KPSS and aggregated to firm x filing-year.
--
-- Run in the BigQuery console (console.cloud.google.com/bigquery). Free tier
-- = 1 TB/month; this query scans well under that (columnar: only the columns
-- referenced below are read).
-- =====================================================================

-- ---------- (Optional) TEST FIRST: one well-known patent -------------
-- Uncomment to sanity-check before the full run (should return a plausible
-- small count for US Patent 6,285,999 "Google PageRank", granted 2001):
--
-- WITH ... (same CTEs below) ...
-- SELECT * FROM final WHERE patent_number = 6285999;

-- ---------- FULL QUERY ----------------------------------------------
WITH pat AS (                                   -- US granted utility patents + grant date
  SELECT
    CAST(REGEXP_EXTRACT(publication_number, r'^US-(\d+)-') AS INT64) AS patno,
    PARSE_DATE('%Y%m%d', CAST(grant_date AS STRING))                 AS grant_dt
  FROM `patents-public-data.patents.publications`
  WHERE country_code = 'US'
    AND grant_date > 0
    AND kind_code IN ('A','B1','B2')            -- granted utility (matches KPSS numeric patent_num)
    AND REGEXP_CONTAINS(publication_number, r'^US-\d+-')
),
edges AS (                                      -- citing patent -> cited patent
  SELECT
    p.publication_number                                            AS citing_pub,
    PARSE_DATE('%Y%m%d', CAST(p.grant_date AS STRING))              AS citing_dt,
    CAST(REGEXP_EXTRACT(c.publication_number, r'^US-(\d+)-') AS INT64) AS cited_patno
  FROM `patents-public-data.patents.publications` p,
       UNNEST(p.citation) c
  WHERE p.country_code = 'US'
    AND p.grant_date > 0
    AND REGEXP_CONTAINS(c.publication_number, r'^US-\d+-')
),
final AS (
  SELECT
    cited.patno                       AS patent_number,
    COUNT(DISTINCT e.citing_pub)      AS cites5yr
  FROM edges e
  JOIN pat cited ON cited.patno = e.cited_patno
  WHERE e.citing_dt >= cited.grant_dt
    AND e.citing_dt <  DATE_ADD(cited.grant_dt, INTERVAL 5 YEAR)     -- 5-year fixed window
    AND EXTRACT(YEAR FROM cited.grant_dt) BETWEEN 1985 AND 2023      -- our sample era
  GROUP BY cited.patno
)
SELECT patent_number, cites5yr
FROM final
ORDER BY patent_number;

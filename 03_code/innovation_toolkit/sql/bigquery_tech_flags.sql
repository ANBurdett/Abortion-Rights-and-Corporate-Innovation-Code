-- =====================================================================
-- bigquery_tech_flags.sql
-- Cross-cutting technology flags on the SAME dimension as AI and climate:
-- purpose-built categories where the patent is long-horizon, uncertain and
-- hard to value, so the Ferreira-Manso-Silva prediction applies.
--
--   biotech  -- genetic engineering, enzymes, peptides, bio-assays
--   pharma   -- medicinal preparations and therapeutic activity
--   nano     -- nanostructures: formation, manufacture, specific uses
--   quantum  -- quantum computing and quantum communication
--
-- Returns ONE ROW PER PATENT, only for patents matching at least one flag,
-- so the result stays small enough for a SINGLE-FILE CSV download (no Cloud
-- Storage bucket, no sharding). Everything not returned is 0 by construction;
-- merge_bq_tech.py fills unmatched KPSS patents with zero.
--
-- Same table, same filters and same patent_number convention as
-- bigquery_green_only.sql, so the KPSS join is identical and validated.
--
-- ---------------------------------------------------------------------
-- CODE DEFINITIONS -- these are pragmatic CPC-based definitions, NOT an
-- exact implementation of the OECD/WIPO concordances. They are close to
-- what the literature uses and easy to adjust, but if a referee asks for
-- "the OECD biotechnology definition" specifically, the official IPC code
-- list should be substituted here.
--
--   biotech : C12N genetic engineering, microorganisms, enzymes
--             C12P fermentation / synthesis using microorganisms
--             C12Q measuring or testing involving enzymes or nucleic acids
--             C12M apparatus for enzymology or microbiology
--             C07K peptides
--             A61K38 peptide preparations   A61K39 vaccines / antibodies
--             A61K48 gene therapy
--   pharma  : A61K medicinal preparations, EXCLUDING A61K8 (cosmetics)
--             A61P therapeutic activity of chemical compounds
--   nano    : B82Y specific uses of nanostructures
--             B82B nanostructures, their manufacture or treatment
--   quantum : G06N10 quantum computing
--             H04L9/08 with quantum key distribution is NOT separable by
--                      code alone, so quantum communication is captured via
--                      H04B10/70 (quantum communication transmission)
-- ---------------------------------------------------------------------
--
-- Output: patent_number (INT), biotech, pharma, nano, quantum (0/1)
--         -> Save results as CSV -> merge_bq_tech.py
-- =====================================================================

WITH pat AS (
  SELECT
    CAST(REGEXP_EXTRACT(p.publication_number, r'^US-(\d+)-') AS INT64) AS patent_number,
    c.code AS cpc_code
  FROM `patents-public-data.patents.publications` p,
       UNNEST(p.cpc) c
  WHERE p.country_code = 'US'
    AND p.grant_date > 0
    AND p.kind_code IN ('A','B1','B2')
    AND REGEXP_CONTAINS(p.publication_number, r'^US-\d+-')
    AND c.code IS NOT NULL
),
flagged AS (
  SELECT
    patent_number,
    MAX(CASE WHEN cpc_code LIKE 'C12N%' OR cpc_code LIKE 'C12P%'
              OR cpc_code LIKE 'C12Q%' OR cpc_code LIKE 'C12M%'
              OR cpc_code LIKE 'C07K%'
              OR cpc_code LIKE 'A61K38%' OR cpc_code LIKE 'A61K39%'
              OR cpc_code LIKE 'A61K48%'
             THEN 1 ELSE 0 END)                                   AS biotech,
    MAX(CASE WHEN (cpc_code LIKE 'A61K%' AND cpc_code NOT LIKE 'A61K8%')
              OR cpc_code LIKE 'A61P%'
             THEN 1 ELSE 0 END)                                   AS pharma,
    MAX(CASE WHEN cpc_code LIKE 'B82Y%' OR cpc_code LIKE 'B82B%'
             THEN 1 ELSE 0 END)                                   AS nano,
    MAX(CASE WHEN cpc_code LIKE 'G06N10%' OR cpc_code LIKE 'H04B10/70%'
             THEN 1 ELSE 0 END)                                   AS quantum
  FROM pat
  GROUP BY patent_number
)
SELECT patent_number, biotech, pharma, nano, quantum
FROM flagged
WHERE biotech = 1 OR pharma = 1 OR nano = 1 OR quantum = 1
ORDER BY patent_number;

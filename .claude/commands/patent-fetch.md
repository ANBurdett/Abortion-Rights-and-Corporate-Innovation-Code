# /patent-fetch

Step-by-step guide for assembling the patent-firm-inventor dataset for this project.

## Step 1 — USPTO PatentsView
Download from https://patentsview.org/download/data-download-tables
Key tables needed:
- `patent.tsv` — patent_id, date, title, type
- `assignee.tsv` — assignee_id, type (company vs. individual), organization name
- `patent_assignee.tsv` — patent_id ↔ assignee_id crosswalk
- `inventor.tsv` — inventor_id, name
- `patent_inventor.tsv` — patent_id ↔ inventor_id crosswalk
- `location.tsv` — location_id, city, state, country
- `inventor_location.tsv` — inventor_id ↔ location_id crosswalk (for inventor state)
- `uspatentcitation.tsv` — patent_id, citation_id, date (for forward citations)
- `cpc_current.tsv` — CPC technology class (for citation scaling)

## Step 2 — Match Patents to Compustat Firms
Use the Kogan, Papanikolaou, Seru, Stoffman (2017) patent-Compustat match.
Available at: https://github.com/KPSS2017/Technological-Innovation-Resource-Allocation-and-Growth-Replication-Package
Or via WRDS: `pat_tech_inn` dataset

Alternative: Noah Stoffman's updated match (see his website at Kelley School).

## Step 3 — Compute Citation-Weighted Patent Value
Forward citations must be scaled by:
- Technology class fixed effects (CPC 4-digit)
- Application year fixed effects
Standard approach: Hall, Jaffe, Trajtenberg (2001, 2005) truncation correction

## Step 4 — Inventor Location Panel
Use inventor location from PatentsView to track:
- State of inventor at time of patent application
- Year-over-year state changes → inventor migration flows
This enables TRAP/DOBBS effects on inventor-level outcomes (separate from firm-level).

## Step 5 — Merge with Treatment Data
- Merge Compustat-matched patents with `TRAP_states_dataset_final.xlsx` on state × year
- For DOBBS: merge on HQ state (Compustat `state`) with trigger-ban indicator
- For distance treatment: merge on county using `2025.07.01_abortionaccess_countyxmonth.dta`

## Key Variables to Construct
- `patents_filed` — count of patents applied for (firm × year)
- `patents_granted` — count of patents granted (firm × year)
- `cite_weighted_patents` — citation-scaled patent value
- `female_inventors_share` — share of female inventors on patents (need gender disambiguation)
- `inventor_in_state` — count of inventors in each state (for ecosystem measure)

## Notes
- Use APPLICATION date (not grant date) — closer to when innovation happened
- PatentsView updates quarterly; use latest snapshot
- For gender disambiguation of inventors: use Genderize.io API or Blevins-Mullen (2015) 

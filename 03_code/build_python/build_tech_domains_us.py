#!/usr/bin/env python3
"""Patents by technology domain, US-inventor patents only (as Table 4), permno x filing year (Table 6).

A patent counts if at least one inventor lives in a US state (interim/pv_patent_state.parquet, the
source of the Table 4 counts). Filing year and permno from KPSS. CPC codes from PatentsView g_cpc_current.
  (1) sw       Software            any CPC code in G06F, G06N, G06Q
  (2) green    Climate             any CPC code in Y02 or Y04S
  (3) pharma   Pharmaceuticals     any CPC code in A61K (excl. A61K8/) or A61P
  (4) biotech  Biotechnology       any CPC code in C12N, C12P, C12Q, C12M, C07K or A61K38/, A61K39/, A61K48/
  (5) telecom  Telecom             main CPC class H04
  (6) elec_xs  Electronics         main CPC class H01, H02, H03 or H10, excluding semiconductors
  (7) semi     Semiconductors      main CPC subclass H01L or H10 (WIPO technology field 8, Schmoch 2008)
  (8) chem     Chemistry           main CPC class in section C, excl. C12
Main CPC = cpc_sequence 0. Not a partition: a patent can be in several domains or none.
Input:  raw KPSS_data_2024.dta, raw patentsview/g_cpc_current.tsv.zip, interim/pv_patent_state.parquet
Output: processed/tech_domains_us_firmyear.dta (permno year sw green pharma biotech telecom elec_xs semi chem)
Was:    scratch rerun_8nov/audit_12nov/g1_build_domains.py (12 Nov 2026); audited from raw 12 Nov (audit_b/z2).
Manos 2026-11-12: new Table 6 (US-inventor counts; software replaces AI; semiconductors replaces optics;
        electronics excludes semiconductors).
"""
import sys, pathlib, zipfile
import pandas as pd
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, INTERIM, USPTO, KPSS

k = pd.read_stata(KPSS, columns=["patent_num", "permno", "filing_date"]).dropna(subset=["permno", "filing_date"])
k["patent_id"] = k.patent_num.astype("int64").astype(str)
k["permno"] = k.permno.astype(int)
k["year"] = (k.filing_date // 10000).astype(int)
us = set(pd.read_parquet(INTERIM / "pv_patent_state.parquet", columns=["patent_id"]).patent_id.astype(str))
k = k[k.patent_id.isin(us)].drop_duplicates("patent_id")
keep = set(k.patent_id)
parts = []
with zipfile.ZipFile(USPTO / "g_cpc_current.tsv.zip") as z:
    for ch in pd.read_csv(z.open(z.namelist()[0]), sep="\t", dtype=str, chunksize=5_000_000,
                          usecols=["patent_id", "cpc_sequence", "cpc_section", "cpc_class", "cpc_subclass", "cpc_group"]):
        parts.append(ch[ch.patent_id.isin(keep)])
c = pd.concat(parts)
sc = c.cpc_subclass.fillna(""); gp = c.cpc_group.fillna("")
anyc = pd.DataFrame({"patent_id": c.patent_id,
    "sw": sc.isin(["G06F", "G06N", "G06Q"]),
    "green": sc.str.startswith("Y02") | sc.eq("Y04S"),
    "pharma": (sc.eq("A61K") & ~gp.str.startswith("A61K8/")) | sc.eq("A61P"),
    "biotech": sc.isin(["C12N", "C12P", "C12Q", "C12M", "C07K"]) | gp.str.contains(r"^A61K(?:38|39|48)/")}).groupby("patent_id").max()
m = c[c.cpc_sequence == "0"].drop_duplicates("patent_id").set_index("patent_id")
semi = m.cpc_subclass.eq("H01L") | m.cpc_subclass.fillna("").str.startswith("H10")
main = pd.DataFrame({"telecom": m.cpc_class.eq("H04"),
    "elec_xs": m.cpc_class.isin(["H01", "H02", "H03", "H10"]) & ~semi, "semi": semi,
    "chem": m.cpc_section.eq("C") & ~m.cpc_class.eq("C12")})
p = k.merge(anyc, left_on="patent_id", right_index=True, how="left").merge(main, left_on="patent_id", right_index=True, how="left")
cols = ["sw", "green", "pharma", "biotech", "telecom", "elec_xs", "semi", "chem"]
p[cols] = p[cols].astype("float").fillna(0).astype(int)
f = p.groupby(["permno", "year"])[cols].sum().reset_index().astype({"permno": "int32", "year": "int16"})
f.to_stata(PROC / "tech_domains_us_firmyear.dta", write_index=False, version=117)
print("wrote tech_domains_us_firmyear.dta", f.shape, f[cols].sum().to_dict())

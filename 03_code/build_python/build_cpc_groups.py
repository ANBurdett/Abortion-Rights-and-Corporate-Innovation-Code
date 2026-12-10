#!/usr/bin/env python3
"""Patent counts by technology group from the main CPC class, permno x filing year (Table 6, columns 5-8).

Each patent is assigned its main CPC class (cpc_sequence 0 in PatentsView g_cpc_current) and counted in
    telecom   Telecommunications             H04
    semis     Semiconductors and electronics H01, H02, H03, H10
    optics    Optics and measurement         G01, G02, G03, G11
    chem      Chemistry                      any class in section C except C12 (biotechnology, column 4)
A patent is in at most one of these four groups, but it can also be an AI, climate, pharma or biotech patent
(columns 1-4). Patents are dated by filing year and linked to permno through KPSS, as everywhere else.

Input:  raw/03_patents/kpss/KPSS_data_2024.dta, raw/03_patents/patentsview/g_cpc_current.tsv.zip
Output: processed/cpc_groups_firmyear.dta  (permno year telecom semis optics chem)
Was:    scratch_domains/groups.py (29 Oct 2026).
Manos 2026-10-29: eight columns in Table 10, about 75% of the sample's patents.
"""
import sys, pathlib, zipfile
import pandas as pd
import pyreadstat
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import PROC, USPTO, KPSS

k, _ = pyreadstat.read_dta(KPSS, usecols=["patent_num", "permno", "filing_date"])
k = k.dropna(subset=["filing_date", "permno"])
k["year"] = (k.filing_date // 10000).astype(int)
k["permno"] = k.permno.astype("int64")
k["patent_id"] = k.patent_num.astype("int64").astype(str)
keep = set(k.patent_id)

parts = []
with zipfile.ZipFile(USPTO / "g_cpc_current.tsv.zip") as z:
    for ch in pd.read_csv(z.open(z.namelist()[0]), sep="\t", usecols=["patent_id", "cpc_sequence", "cpc_class"],
                          dtype=str, chunksize=5_000_000):
        parts.append(ch[(ch.cpc_sequence == "0") & ch.patent_id.isin(keep)][["patent_id", "cpc_class"]])
d = k.merge(pd.concat(parts), on="patent_id")

d["telecom"] = d.cpc_class.eq("H04").astype(int)
d["semis"] = d.cpc_class.isin(["H01", "H02", "H03", "H10"]).astype(int)
d["optics"] = d.cpc_class.isin(["G01", "G02", "G03", "G11"]).astype(int)
d["chem"] = (d.cpc_class.str[0].eq("C") & ~d.cpc_class.eq("C12")).astype(int)

f = d.groupby(["permno", "year"])[["telecom", "semis", "optics", "chem"]].sum().reset_index()
f["permno"] = f.permno.astype("int32")
f["year"] = f.year.astype("int16")
f.to_stata(PROC / "cpc_groups_firmyear.dta", write_index=False, version=117)
print("wrote cpc_groups_firmyear.dta", f.shape, f[["telecom", "semis", "optics", "chem"]].sum().to_dict())

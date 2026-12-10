#!/usr/bin/env python3
"""
build_ai_patents.py -- firm x FILING-year AI-patent counts.
Uses the USPTO AI Patents Dataset (AIPD; Giczy-Pairolero-Toole 2022) shipped as
ai_model_predictions(2023).dta. An AI patent = predict50_any_ai==1 (>=50% AI prob).
doc_id IS the patent number -> link to KPSS for permno + filing year.

INPUTS:  01_data/ai_patent_data/ai_model_predictions(2023).dta   (15.4M patents)
         01_data/Patent_data/KPSS_data_2024.dta
OUTPUT:  00_final_new_version/01_data/processed/ai_patents_firmyear.dta (permno, year, ai_patents, tot_patents)

Robustness note: predict50 is the lenient threshold (18.5% of patents). Stricter
thresholds predict86_any_ai / predict93_any_ai are available for robustness.
"""
import pyreadstat, pandas as pd
ROOT = "/Users/epyrgiotakis/Desktop/Additional_papers/Paper_with_Alejandro"
OUT  = f"{ROOT}/00_final_new_version/01_data/processed/ai_patents_firmyear.dta"

# AI patents (predict50_any_ai==1); doc_id -> patent number
ai, _ = pyreadstat.read_dta(f"{ROOT}/00_final_new_version/01_data/raw/ai_patent_data/ai_model_predictions(2023).dta",
                            usecols=["doc_id", "flag_patent", "predict50_any_ai"])
ai = ai[ai["predict50_any_ai"] == 1].copy()
ai["patent_num"] = pd.to_numeric(ai["doc_id"], errors="coerce")
ai = ai.dropna(subset=["patent_num"])
ai_set = set(ai["patent_num"].astype("int64").tolist())
print(f"AI patents (predict50): {len(ai_set):,}")

# KPSS: patent_num -> permno, filing year; flag AI
k, _ = pyreadstat.read_dta(f"{ROOT}/00_final_new_version/01_data/raw/Patent_data/KPSS_data_2024.dta",
                           usecols=["patent_num", "permno", "filing_date"])
k = k.dropna(subset=["permno", "filing_date"]).copy()
k["patent_num"] = k["patent_num"].astype("int64")
k["year"] = (k["filing_date"].astype("int64") // 10000).astype(int)
k["ai"] = k["patent_num"].isin(ai_set).astype(int)

g = (k.groupby(["permno", "year"])
       .agg(ai_patents=("ai", "sum"), tot_patents=("ai", "size")).reset_index())
g["ai_patents"] = g["ai_patents"].astype("int64")
g["tot_patents"] = g["tot_patents"].astype("int64")
pyreadstat.write_dta(g, OUT)
print(f"wrote {OUT}: {len(g):,} firm-years, {(g.ai_patents>0).sum():,} with AI>0")

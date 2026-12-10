"""16 Nov 2026 (Manos): option 2 = US-only citations. Output: cites_us_firmyear.dta (permno year cites_us pat_chk)."""
# US-only citations: 5-yr citations (from grant) of exactly the patents counted in `patents`
# (distinct US-inventor utility patents, KPSS permno, filing year) -- same rows as build_firm_year_analysis.py.
import pandas as pd
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from paths import RAW, PROC, INTERIM, KPSS
R=str(RAW/"03_patents")+"/"
D=str(PROC)+"/"
NONSTATE={"PR","VI","MH","GU","AS","MP"}
pat=pd.read_parquet(D+"interim/pv_patent_state.parquet",columns=["patent_id","state","app_year"])
pat=pat[pat.patent_id.str.isdigit()&~pat.state.isin(NONSTATE)]; pat["year"]=pat.app_year.astype(int); pat=pat[pat.year.between(1926,2024)]
k=pd.read_stata(KPSS,columns=["patent_num","permno"]).dropna(subset=["permno"])
k["patent_id"]=k.patent_num.astype("int64").astype(str); k["permno"]=k.permno.astype(int); k=k[["patent_id","permno"]].drop_duplicates()
c=pd.read_csv(R+"bigquery/cites5yr_20260724.csv"); c["patent_id"]=c.patent_number.astype(str)
p=pat[["patent_id","year"]].drop_duplicates().merge(k,on="patent_id").merge(c[["patent_id","cites5yr"]],on="patent_id",how="left")
p["cites5yr"]=p.cites5yr.fillna(0)
fy=p.groupby(["permno","year"],as_index=False).agg(cites_us=("cites5yr","sum"),pat_chk=("patent_id","nunique"))
fy.to_stata(PROC/"cites_us_firmyear.dta",write_index=False,version=117)
a=pd.read_stata(D+"firm_year_analysis.dta",columns=["permno","year","patents"]).merge(fy,on=["permno","year"],how="left").fillna(0)
print("patent counts identical:", (a.patents==a.pat_chk).all(), "| firm-years", len(fy), "| cites_us total", fy.cites_us.sum())

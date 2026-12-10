"""
Figure: inventor hubs of the sample firms and the states that adopt a TRAP law.

Counties are shaded by the number of distinct inventors of the 778 sample firms
(treated and control) living in the county over 1991-2018, log(1 + inventors).
The sixteen adopting states are outlined, with the year of their first TRAP law.
The eight states with a TRAP law before 1990 (treated throughout, excluded) are hatched.

In:  02_data/03_processed/interim/inventor_firm_year.parquet (PatentsView, county of residence)
     02_data/03_processed/trap_stack.dta (sample firms)
     02_data/01_raw/05_places/census_county_shp/cb_2023_us_county_500k.shp (Census)
Out: 04_output/figures/fig_map_inventor_hubs.{pdf,png}
"""
import warnings
import numpy as np, pandas as pd, geopandas as gpd
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import Normalize
from matplotlib.cm import ScalarMappable
from matplotlib.patches import Patch
from matplotlib.lines import Line2D
from shapely import make_valid
warnings.filterwarnings("ignore")

import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "build_python"))
from paths import ROOT
R = str(ROOT) + "/"
# Manos 2026-11-03: more intense colours, Blues truncated to 0.30-1.0; no city names
from matplotlib.colors import LinearSegmentedColormap
_b = matplotlib.colormaps["Blues"] if hasattr(matplotlib, "colormaps") else matplotlib.cm.get_cmap("Blues")
CMAP = LinearSegmentedColormap.from_list("Blues_30_100", _b(np.linspace(0.30, 1.0, 256)))
CTY, EDGE, STATE, TXT, TRAP = "#F2F1EE", "#D8D7D2", "#BFBEB9", "#111827", "#B91C1C"

# TRAP adopting states, year of the first law (Table 1, Austin and Harper 2019)
# Manos 2026-11-26: Nebraska 2001 added (JPT), Tennessee 2012 (was 2015) -> the 16 treated states of Table 1
FIRST = {"SC": 1996, "KY": 1998, "UT": 1998, "MI": 1999, "OH": 1999, "AZ": 2000, "NE": 2001, "TX": 2004,
         "MS": 2005, "MD": 2012, "PA": 2012, "TN": 2012, "VA": 2012, "LA": 2014, "ND": 2014, "FL": 2016}
ALWAYS = ["AK", "CT", "GA", "IL", "IN", "MO", "RI", "WI"]

# ---------- inventors of the sample firms, 1991-2018 ----------
firms = set(pd.read_stata(R + "02_data/03_processed/trap_stack.dta", columns=["permno"]).permno.astype(int))
inv = pd.read_parquet(R + "02_data/03_processed/interim/inventor_firm_year.parquet",
                      columns=["inventor_id", "app_year", "permno", "county_fips"])
inv = inv[inv.permno.astype(int).isin(firms) & inv.app_year.between(1991, 2018)]
inv["county_fips"] = inv.county_fips.astype(str).str.zfill(5)
cnt = inv.drop_duplicates(["inventor_id", "county_fips"]).groupby("county_fips").size().rename("ninv")
print(f"inventors {inv.inventor_id.nunique():,} | counties with an inventor {len(cnt):,}")

# ---------- geography ----------
cty = gpd.read_file(R + "02_data/01_raw/05_places/census_county_shp/cb_2023_us_county_500k.shp").to_crs("EPSG:5070")
cty["fips5"] = cty.STATEFP + cty.COUNTYFP
cty["geometry"] = cty.geometry.apply(make_valid)
cty = cty[~cty.STUSPS.isin(["AK", "HI", "PR", "VI", "GU", "MP", "AS"])].reset_index(drop=True)
cty = cty.merge(cnt, left_on="fips5", right_index=True, how="left")
cty["val"] = np.log1p(cty.ninv.fillna(0))
states = cty.dissolve(by="STUSPS").reset_index()
VMAX = cty.val.max()

# ---------- plot ----------
plt.rcParams["font.family"] = "Times New Roman"
fig, ax = plt.subplots(figsize=(9.0, 5.8))
ax.set_axis_off()
cty.plot(ax=ax, facecolor=CTY, edgecolor=EDGE, linewidth=.15, zorder=1, rasterized=True)
cty[cty.ninv > 0].plot(ax=ax, column="val", cmap=CMAP, vmin=0, vmax=VMAX, edgecolor="none", zorder=2, rasterized=True)
states.boundary.plot(ax=ax, color=STATE, linewidth=.45, zorder=3)
alw = states[states.STUSPS.isin(ALWAYS)]
alw.plot(ax=ax, facecolor="none", edgecolor="#6B7280", hatch="////", linewidth=0, zorder=4)
alw.boundary.plot(ax=ax, color="#6B7280", linewidth=.6, zorder=5)
tr = states[states.STUSPS.isin(FIRST)]
tr.boundary.plot(ax=ax, color=TRAP, linewidth=1.3, zorder=6)
LAB = dict(fontsize=7.5, color=TRAP, fontweight="bold", zorder=7, ha="center", va="center",
           bbox=dict(boxstyle="round,pad=0.15", facecolor="white", edgecolor="none", alpha=.8))
for _, r in tr.iterrows():
    g = r.geometry
    # label inside the largest part of the state (Michigan: the Lower Peninsula)
    if g.geom_type == "MultiPolygon":
        g = max(g.geoms, key=lambda q: q.area)
    p = g.representative_point()
    txt = f"{r.STUSPS}\n{FIRST[r.STUSPS]}"
    if r.STUSPS == "MD":
        # small state: label offshore with a leader line
        ax.annotate(txt, xy=(p.x, p.y), xytext=(p.x + 260000, p.y - 60000), **LAB,
                    arrowprops=dict(arrowstyle="-", color=TRAP, lw=.7))
    else:
        ax.text(p.x, p.y, txt, **LAB)

cax = fig.add_axes([0.30, 0.125, 0.40, 0.018])
cb = fig.colorbar(ScalarMappable(norm=Normalize(0, VMAX), cmap=CMAP), cax=cax, orientation="horizontal")
ticks = [0, 10, 100, 1000, 10000]
cb.set_ticks([np.log1p(t) for t in ticks if np.log1p(t) <= VMAX])
cb.set_ticklabels([f"{t:,}" for t in ticks if np.log1p(t) <= VMAX])
cb.set_label("Inventors of sample firms living in the county, 1991–2018 (log scale)", fontsize=9, color=TXT)
cb.ax.tick_params(labelsize=8, length=2)
cb.outline.set_linewidth(.4)
fig.legend(handles=[Line2D([0], [0], color=TRAP, lw=1.6, label="State adopting a TRAP law (year of first law)"),
                    Patch(facecolor="white", edgecolor="#6B7280", hatch="////", label="TRAP law before 1990 (excluded)")],
           loc="lower center", ncol=2, frameon=False, fontsize=9, bbox_to_anchor=(.5, -0.035))
fig.savefig(R + "04_output/figures/fig_map_inventor_hubs.pdf", bbox_inches="tight", facecolor="white", dpi=400)
fig.savefig(R + "04_output/figures/fig_map_inventor_hubs.png", bbox_inches="tight", facecolor="white", dpi=300)
print("saved")

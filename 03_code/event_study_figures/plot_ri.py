"""plot_ri.py -- randomization-inference histograms (Figure 2), in the style of plot_es.py:
bold left-aligned panel titles, no title inside the image, light horizontal grid. Binary
treatment blue, continuous orange. The actual t-statistic (rep 0; since 14 Nov the plot shows t-statistics) is the solid line; the text
gives the one-sided p-value, the share of draws with placebo <= actual (Table 5 Panel C). All panels share
one x-axis so the spread can be compared across columns; the text sits on the side of the
panel away from the actual line.

The csv comes from f02_trap_randomization.do: columns panel, line, rep, b (rep 0 = actual).
Usage:  python3 plot_ri.py <csv> <output path without extension>
Writes: <output>.pdf and <output>.png
"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np

CSV, OUT = sys.argv[1], sys.argv[2]
plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "xtick.labelsize": 11, "ytick.labelsize": 11})
COLOR = {"Binary": "#1f4e8c", "Continuous": "#d95f02"}
d = pd.read_csv(CSV)
panels = sorted(d.panel.unique())

fig, ax = plt.subplots(2, 2, figsize=(11.0, 7.6), sharex=True)
pad = 0.03 * (d.b.max() - d.b.min())
lo, hi = d.b.min() - pad, d.b.max() + pad
bins = np.linspace(lo, hi, 41)
for a, p in zip(ax.flat, panels):
    e = d[d.panel == p]
    c = COLOR[e.line.iloc[0]]
    actual = e[e.rep == 0].b.iloc[0]
    b = e[e.rep > 0].b
    pval = (b <= actual).mean()
    a.hist(b, bins=bins, color=c, alpha=0.35, edgecolor="white")
    a.axvline(actual, color=c, lw=2.2)
    a.axvline(0, color="#888", lw=0.9, ls=":")
    a.grid(axis="y", alpha=0.25)
    a.set_title(p, fontsize=13, fontweight="bold", loc="left")
    a.set_xlim(lo, hi)
    a.tick_params(labelbottom=True)
    a.set_xlabel("Placebo t-statistic")
    a.set_ylabel("Placebo draws")
    # text on the side away from the actual line, so the two never overlap
    right = actual < (lo + hi) / 2
    a.text(0.97 if right else 0.03, 0.95, f"Actual t-statistic {actual:.2f}\np-value {pval:.3f}",
           transform=a.transAxes, va="top", ha="right" if right else "left", fontsize=11)
fig.tight_layout()
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

"""plot_pscore.py -- Figure B1: kernel densities of the propensity score (in percent) of
treated and control firms, Panel A before and Panel B after the matching. House style:
panels stacked, bold left-aligned panel titles, no title inside the image, legend below.
Treated blue, control orange. The x-axis is cut at the 99.9th percentile of the score.
Usage:  python3 plot_pscore.py <csv: treated, matched, ps> <output path without extension>
"""
import sys
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from scipy.stats import gaussian_kde

CSV, OUT = sys.argv[1], sys.argv[2]
plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "xtick.labelsize": 11, "ytick.labelsize": 11})
d = pd.read_csv(CSV)
xmax = d.ps.quantile(0.999)
x = np.linspace(0, xmax, 400)
panels = [("Panel A: Before matching", d), ("Panel B: After matching", d[d.matched == 1])]
fig, ax = plt.subplots(2, 1, figsize=(7.0, 6.4), sharex=True)
for a, (title, s) in zip(ax, panels):
    for tr, lab, c, ls in [(1, "Treated firms", "#1f4e8c", "-"), (0, "Control firms", "#d95f02", "--")]:
        v = s.loc[s.treated == tr, "ps"].values
        a.plot(x, gaussian_kde(v)(x), ls, color=c, lw=1.8, label=f"{lab} (N = {len(v):,})")
    a.set_title(title, fontsize=13, fontweight="bold", loc="left")
    a.set_ylabel("Density")
    a.grid(axis="y", alpha=0.25)
    a.legend(loc="upper right", frameon=False, fontsize=10)
ax[-1].set_xlabel("Propensity score (%)")
ax[-1].set_xlim(0, xmax)
fig.tight_layout()
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

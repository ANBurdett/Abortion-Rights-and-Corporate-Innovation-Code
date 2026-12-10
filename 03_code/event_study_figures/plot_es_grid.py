"""plot_es_grid.py -- event-study figure as a grid of panels, two columns, filled row by row.
Same house style as plot_es.py: bold left-aligned panel titles, no title inside the image,
hollow markers, filled base year, dotted line at the adoption year, light horizontal grid,
legend below; binary blue, continuous orange, offset horizontally; 95% intervals.
Panels in the same column share the vertical scale.

The csv comes from an f_*.do file: columns panel, line, k, b, se. Panels are drawn in the
order they first appear; t = -1 is the base year and is added here.
Usage:  python3 plot_es_grid.py <csv> <output path without extension>
Writes: <output>.pdf and <output>.png
Manos 2026-11-06: written for Figure B2 (3 x 2, patents left, citations right).
"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

CSV, OUT = sys.argv[1], sys.argv[2]
Z = 1.96
NC = 2
plt.rcParams.update({"font.size": 11, "axes.titlesize": 11.5, "axes.labelsize": 11,
                     "xtick.labelsize": 10, "ytick.labelsize": 10})
d = pd.read_csv(CSV)
panels = list(dict.fromkeys(d.panel))
lines = list(dict.fromkeys(d.line))
STYLE = {"Binary": ("#1f4e8c", "o"), "Continuous": ("#d95f02", "^")}
KS = list(range(-5, 6))
NR = (len(panels) + NC - 1) // NC

fig, ax = plt.subplots(NR, NC, figsize=(10.0, 3.3 * NR), sharex=True, sharey="col", squeeze=False)
for i, p in enumerate(panels):
    a = ax[i // NC, i % NC]
    a.axhline(0, color="#888", lw=0.9)
    a.axvline(-0.5, color="#bbb", ls=":", lw=1.0)
    here = [ln for ln in lines if ((d.panel == p) & (d.line == ln)).any()]
    offset = {ln: (j - (len(here) - 1) / 2) * 0.24 for j, ln in enumerate(here)}
    for ln in here:
        c, m = STYLE[ln]
        e = d[(d.panel == p) & (d.line == ln)]
        e = pd.concat([e, pd.DataFrame({"k": [-1], "b": [0.0], "se": [0.0]})]).sort_values("k")
        x = e.k + offset[ln]
        a.errorbar(x, e.b, yerr=Z * e.se, fmt=m + "-", color=c, ecolor=c, elinewidth=1.2,
                   capsize=2.5, ms=4.5, mfc="white", mew=1.3, label=ln)
        a.scatter([-1 + offset[ln]], [0], color=c, marker=m, zorder=5, s=36)
    a.set_xticks(KS)
    a.grid(axis="y", alpha=0.25)
    a.set_title(p, fontweight="bold", loc="left")
    if i % NC == 0:
        a.set_ylabel("Coefficient")
for a in ax[-1, :]:
    a.set_xlabel("Years relative to TRAP adoption ($t=-1$ base)")
h, l = ax[0, 0].get_legend_handles_labels()
fig.legend(h, l, loc="lower center", ncol=len(lines), frameon=False, bbox_to_anchor=(0.5, -0.005))
fig.tight_layout(rect=(0, 0.03, 1, 1))
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

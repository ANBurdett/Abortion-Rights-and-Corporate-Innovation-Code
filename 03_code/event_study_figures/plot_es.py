"""plot_es.py -- event-study figure in the house style (as f_c3_3_plot.py in the Alejandro
response): panels stacked vertically, bold left-aligned panel titles, no title inside the
image, hollow markers, filled base year, dotted line at the adoption year, light horizontal
grid, legend below. Lines within a panel are offset horizontally. Binary treatment is
blue, continuous treatment orange (Manos 2026-10-27). 95% intervals unless a third argument
gives the level (90 or 95).

The csv comes from an f_*.do file: columns panel, line, k, b, se. Panels and lines are drawn
in the order they first appear; t = -1 is the base year and is added here.
Usage:  python3 plot_es.py <csv> <output path without extension> [ci level, default 95] [sharey] [wide]
        sharey puts every panel on the same vertical scale (Figure 6, Manos 2026-10-28).
        wide: shorter panels at the standard width, so five panels fit a page (Figure 3; Manos 2026-11-06).
        tall: one taller panel (Figure 4; Manos 2026-11-06). An empty panel name draws no panel title.
        ban: x-axis labelled relative to the ban (Dobbs, Figure 7). The x-axis spans the k in the csv.
Writes: <output>.pdf and <output>.png
"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

CSV, OUT = sys.argv[1], sys.argv[2]
Z = {95: 1.96, 90: 1.645}[int(sys.argv[3]) if len(sys.argv) > 3 else 95]
SHAREY = "sharey" in sys.argv[4:]
WIDE = "wide" in sys.argv[4:]
TALL = "tall" in sys.argv[4:]
BAN = "ban" in sys.argv[4:]
plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "xtick.labelsize": 11, "ytick.labelsize": 11})
d = pd.read_csv(CSV)
panels = list(dict.fromkeys(d.panel))
lines = list(dict.fromkeys(d.line))
STYLE = {"Binary": ("#1f4e8c", "o"), "Continuous": ("#d95f02", "^")}
KS = list(range(min(int(d.k.min()), -1), int(d.k.max()) + 1))

fig, ax = plt.subplots(len(panels), 1, figsize=(7.0, 2.75 * len(panels)) if WIDE else ((7.0, 4.4) if TALL else (7.0, 3.3 * len(panels))), sharex=True, sharey=SHAREY, squeeze=False)
ax = ax[:, 0]
for a, p in zip(ax, panels):
    a.axhline(0, color="#888", lw=0.9)
    a.axvline(-0.5, color="#bbb", ls=":", lw=1.0)
    here = [ln for ln in lines if ((d.panel == p) & (d.line == ln)).any()]
    offset = {ln: (i - (len(here) - 1) / 2) * 0.24 for i, ln in enumerate(here)}
    for ln in here:
        c, m = STYLE[ln]
        e = d[(d.panel == p) & (d.line == ln)]
        e = pd.concat([e, pd.DataFrame({"k": [-1], "b": [0.0], "se": [0.0]})]).sort_values("k")
        x = e.k + offset[ln]
        a.errorbar(x, e.b, yerr=Z * e.se, fmt=m + "-", color=c, ecolor=c, elinewidth=1.3,
                   capsize=3, ms=5, mfc="white", mew=1.4, label=ln if len(here) > 1 else None)
        a.scatter([-1 + offset[ln]], [0], color=c, marker=m, zorder=5, s=44)
    a.set_xticks(KS)
    a.grid(axis="y", alpha=0.25)
    if isinstance(p, str) and p.strip():
        a.set_title(p, fontsize=13, fontweight="bold", loc="left")
    a.set_ylabel("Coefficient", fontsize=12)
ax[-1].set_xlabel(("Years relative to the ban" if BAN else "Years relative to TRAP adoption") + " ($t=-1$ base)", fontsize=12)
legend = max(d[d.panel == p].line.nunique() for p in panels) > 1
if legend:
    h, l = ax[0].get_legend_handles_labels()
    fig.legend(h, l, loc="lower center", ncol=len(lines), fontsize=11, frameon=False,
               bbox_to_anchor=(0.5, -0.005))
    fig.tight_layout(rect=(0, 0.04 if len(panels) == 1 else 0.025, 1, 1))
else:
    fig.tight_layout()
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

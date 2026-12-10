"""plot_es_windows.py -- event study on three-year blocks, grid of panels, two columns, filled row by row.
Same house style as plot_es_grid.py: bold left-aligned panel titles, no title inside the image,
hollow markers, filled base block, dotted line at adoption, light horizontal grid, legend below
(only when a panel has two lines); binary blue, continuous orange, offset horizontally; 95% intervals.
The x-axis has three points: pre block (years -6 to -4), base block (-3 to -1, added here), post block (0 to +2).

The csv comes from an f_*.do file: columns panel, line, k (-2 or 0), b, se. Panels are drawn in the
order they first appear. Line "Within" is drawn in blue with no legend.
Usage:  python3 plot_es_windows.py <csv> <output path without extension> [sharelast]
        sharelast: the two panels of the last row share the vertical scale.
Writes: <output>.pdf and <output>.png
Manos 2026-11-23: written for Figures 4 and 5 (Bernstein blocks).
Manos 2026-11-28: optional second post block (k = 1, years +3 to +5) for Figure B5.
Manos 2026-11-23: points without connecting lines (three points are not a trend), the adoption block shaded,
            ticks "Pre / Base / Post block (years ...)", one axis title "Three-year blocks relative to TRAP adoption" (Table 7 term); male panel on its own scale.
"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

CSV, OUT = sys.argv[1], sys.argv[2]
SHARELAST = "sharelast" in sys.argv[3:]
Z = 1.96
NC = 2
plt.rcParams.update({"font.size": 11, "axes.titlesize": 11.5, "axes.labelsize": 11,
                     "xtick.labelsize": 10, "ytick.labelsize": 10})
d = pd.read_csv(CSV)
panels = list(dict.fromkeys(d.panel))
lines = list(dict.fromkeys(d.line))
STYLE = {"Binary": ("#1f4e8c", "o"), "Continuous": ("#d95f02", "^"), "Within": ("#1f4e8c", "o")}
KS = [-2, -1, 0]
LAB = ["Pre block\n($-6$ to $-4$)", "Base block\n($-3$ to $-1$)", "Post block\n(0 to $+2$)"]
if (d.k == 1).any():   # second post block (Figure B5, 28 Nov 2026)
    KS, LAB = KS + [1], LAB + ["Post block 2\n($+3$ to $+5$)"]
NR = (len(panels) + NC - 1) // NC

fig, ax = plt.subplots(NR, NC, figsize=(8.6, 3.0 * NR if NR > 1 else 4.4), squeeze=False)   # one row (B5): taller panels
for i, p in enumerate(panels):
    a = ax[i // NC, i % NC]
    a.axvspan(-0.5, KS[-1] + 0.5, color="#eeeeee", zorder=0)
    a.axhline(0, color="#888", lw=0.9)
    a.axvline(-0.5, color="#bbb", ls=":", lw=1.0)
    here = [ln for ln in lines if ((d.panel == p) & (d.line == ln)).any()]
    offset = {ln: (j - (len(here) - 1) / 2) * 0.12 for j, ln in enumerate(here)}
    for ln in here:
        c, m = STYLE[ln]
        e = d[(d.panel == p) & (d.line == ln)]
        e = pd.concat([e, pd.DataFrame({"k": [-1], "b": [0.0], "se": [0.0]})]).sort_values("k")
        x = e.k + offset[ln]
        a.errorbar(x, e.b, yerr=Z * e.se, fmt=m, color=c, ecolor=c, elinewidth=1.6,
                   capsize=4, ms=6.5, mfc="white", mew=1.6, label=ln if ln != "Within" else None)
        a.scatter([-1 + offset[ln]], [0], color=c, marker=m, zorder=5, s=55)
    a.set_xticks(KS)
    a.set_xticklabels(LAB)
    a.set_xlim(-2.5, KS[-1] + 0.5)
    a.margins(y=0.08)
    a.grid(axis="y", alpha=0.25)
    a.set_title(p, fontweight="bold", loc="left")
    if i % NC == 0:
        a.set_ylabel("Coefficient")
for j in range(len(panels), NR * NC):
    ax[j // NC, j % NC].axis("off")
if SHARELAST:
    a0, a1 = ax[-1, 0], ax[-1, 1]
    lo = min(a0.get_ylim()[0], a1.get_ylim()[0])
    hi = max(a0.get_ylim()[1], a1.get_ylim()[1])
    a0.set_ylim(lo, hi)
    a1.set_ylim(lo, hi)
SC = 1.0   # one row (B5) is handled below
LY, LB = (0.0, 0.0) if NR < 2 else (0.06, 0.08)   # axis-title height, bottom margin (one-row figures are shorter)
fig.supxlabel("Three-year blocks, years relative to TRAP adoption", y=LY if any(ln != "Within" for ln in lines) else 0.0, fontsize=11)
h, l = ax[0, 0].get_legend_handles_labels()
if h and NR < 2:   # one row (B5): axis title just under the ticks, legend just under the title
    fig.tight_layout()
    fig.legend(h, l, loc="upper center", ncol=len(h), frameon=False, bbox_to_anchor=(0.5, 0.0))
elif h:
    fig.legend(h, l, loc="lower center", ncol=len(h), frameon=False, bbox_to_anchor=(0.5, -0.005))
    fig.tight_layout(rect=(0, LB, 1, 1))
else:
    fig.tight_layout()
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

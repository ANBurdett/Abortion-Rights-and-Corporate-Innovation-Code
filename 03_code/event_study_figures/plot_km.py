"""plot_km.py -- Figure 7: Kaplan-Meier curves of the share of treated and control firms
still listed (not delisted for performance reasons) by month from the start of the
adoption year. House style: no title inside the image, light horizontal grid, legend
inside. Treated blue (solid), control orange (dashed).
Usage:  python3 plot_km.py <csv: treated, t, km> <output path without extension>
"""
import sys
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

CSV, OUT = sys.argv[1], sys.argv[2]
plt.rcParams.update({"font.size": 12, "axes.labelsize": 12, "xtick.labelsize": 11, "ytick.labelsize": 11})
d = pd.read_csv(CSV).sort_values(["treated", "t"])
fig, a = plt.subplots(figsize=(7.0, 3.6))
for tr, lab, c, ls in [(1, "Treated firms", "#1f4e8c", "-"), (0, "Control firms", "#d95f02", "--")]:
    s = d[d.treated == tr]
    a.step([0] + list(s.t), [100.0] + list(100 * s.km), where="post", color=c, ls=ls, lw=1.8, label=lab)
a.set_xlim(0, 60)
a.set_xticks([0, 12, 24, 36, 48, 60])
a.set_xlabel("Months since the start of the adoption year")
a.set_ylabel("Share still listed (%)")
a.grid(axis="y", alpha=0.25)
a.legend(loc="lower left", frameon=False)
fig.tight_layout()
fig.savefig(OUT + ".pdf", bbox_inches="tight")
fig.savefig(OUT + ".png", dpi=200, bbox_inches="tight")
print("wrote", OUT)

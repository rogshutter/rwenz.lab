# SPDX-FileCopyrightText: 2026 Rodrigue GASORE
# SPDX-License-Identifier: GPL-3.0-or-later

"""Produit la figure du carré de référence à partir des sorties du simulateur."""

import csv
import io
from pathlib import Path
import subprocess

import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parent
SQUARE = (ROOT / "square.txt").read_text(encoding="utf-8")


def trace(widthUs, correctionUs):
    run = subprocess.run([str(ROOT / "build" / "simulate"), str(widthUs), str(correctionUs)],
                         input=SQUARE, text=True, capture_output=True, check=True)
    return [r for r in csv.DictReader(io.StringIO(run.stdout)) if r["event"] != "travel"]


def series(rows, key):
    return [float(r[key]) for r in rows]


fig, axes = plt.subplots(1, 2, figsize=(10, 5.4))
fig.subplots_adjust(top=0.79, left=0.08, right=0.97, bottom=0.17, wspace=0.23)
fig.suptitle("Simulation du carré de 40 mm", x=0.08, ha="left", y=0.97,
             fontsize=17, weight="bold", color="#152c40")
for axis, widthUs in zip(axes, [4, 12]):
    raw = trace(widthUs, 0)
    corrected = trace(widthUs, 5)
    for rows, color, label in [(raw, "#c44b22", "Sans correction"),
                               (corrected, "#00796f", "Correction de ±5 µs")]:
        axis.plot(series(rows, "sim_x_mm"), series(rows, "sim_y_mm"),
                  color=color, linewidth=1.6, label=label)
    axis.plot(series(raw, "x_mm"), series(raw, "y_mm"), "--", color="#27384b",
              linewidth=1, label="Cible")
    axis.set(aspect="equal", xlim=(-23, 23), ylim=(67, 113), xlabel="x (mm)",
             xticks=range(-20, 21, 10), yticks=range(70, 111, 10))
    axis.set_title(f"Jeu supposé de {widthUs} µs", fontsize=12)
    axis.set_axisbelow(True)
    axis.grid(color="#e1e6ed")
    for spine in axis.spines.values():
        spine.set_visible(False)
    axis.tick_params(length=0, labelsize=9)
    peaks = [max(series(r, "error_mm")) for r in (raw, corrected)]
    caption = f"Écart maximal   {peaks[0]:.2f} → {peaks[1]:.2f} mm".replace(".", ",")
    axis.text(0.5, -0.22, caption, ha="center", transform=axis.transAxes, weight="bold")
axes[0].set_ylabel("y (mm)")
fig.legend(*axes[0].get_legend_handles_labels(), ncol=3, frameon=False,
           loc="upper left", bbox_to_anchor=(0.07, 0.915))
fig.savefig(ROOT / "build" / "square.png", dpi=150)

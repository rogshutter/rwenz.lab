# SPDX-FileCopyrightText: 2026 Rodrigue GASORE
# SPDX-License-Identifier: GPL-3.0-or-later
"""Dépouiller un carré central et dix retours sans dépendance externe."""
import csv
import itertools
import math
from pathlib import Path
import sys


def evaluate(rows):
    pts = {}
    for row in rows:
        key = row["point"].strip()
        if key in pts:
            raise ValueError("Point répété dans le fichier")
        pair = tuple(float(row[k].replace(",", ".")) for k in ("x_mm", "y_mm"))
        if not all(math.isfinite(x) for x in pair):
            raise ValueError("Mesure non finie")
        pts[key] = pair
    keys = [f"R{i}" for i in range(1, 11)]
    if set(pts) != set("ABCD") | set(keys):
        raise ValueError("Attendu A à D et R1 à R10")
    sides = [math.dist(pts[a], pts[b]) for a, b in zip("ABCD", "BCDA")]
    diagonals = [math.dist(pts[a], pts[b]) for a, b in ["AC", "BD"]]
    spread = max(math.dist(pts[i], pts[j]) for i, j in itertools.combinations(keys, 2))
    error = max(abs(d-40) for d in sides)
    return sides, diagonals, error, spread


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage : python tools/measure.py chemin/mesures.csv")
    try:
        with Path(sys.argv[1]).open(encoding="utf-8-sig", newline="") as f:
            sides, diagonals, error, spread = evaluate(csv.DictReader(f, delimiter=";"))
    except (OSError, KeyError, ValueError, AttributeError, TypeError) as exc:
        sys.exit(f"Relevé incomplet ou invalide ({exc})")
    print("AB BC CD DA (mm)", *(round(d, 3) for d in sides))
    print("AC BD (mm)", *(round(d, 3) for d in diagonals))
    print(f"E5 | erreur maximale {error:.3f} mm |", "OK" if error <= 3 else "REPRISE")
    print(f"E6 | dispersion {spread:.3f} mm |", "OK" if spread <= 2 else "REPRISE")
    sys.exit(0 if error <= 3 and spread <= 2 else 1)

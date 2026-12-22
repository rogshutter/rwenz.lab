# SPDX-FileCopyrightText: 2026 Rodrigue GASORE
# SPDX-License-Identifier: GPL-3.0-or-later

import csv
import io
import math
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parent
PROGRAM = ROOT / "build" / "simulate"
SQUARE = (ROOT / "square.txt").read_text(encoding="utf-8")


def simulate(drawing, widthUs=0, correctionUs=0):
    result = subprocess.run(
        [str(PROGRAM), str(widthUs), str(correctionUs)],
        input=drawing, capture_output=True, text=True, check=True,
    )
    return list(csv.DictReader(io.StringIO(result.stdout)))


def errors(drawing, widthUs, correctionUs):
    samples = [float(row["error_mm"]) for row in simulate(drawing, widthUs, correctionUs)
               if row["event"] != "travel"]
    return math.sqrt(sum(e * e for e in samples) / len(samples)), max(samples)


class SimulationTests(unittest.TestCase):
    def testSquare(self):
        rows = [r for r in simulate(SQUARE) if r["event"] != "travel"]
        self.assertEqual(len(rows), 321)
        self.assertEqual(rows[0]["event"], "start")
        for i, corner in enumerate([(-20, 70), (20, 70), (20, 110), (-20, 110), (-20, 70)]):
            row = rows[80 * i]
            self.assertEqual((float(row["x_mm"]), float(row["y_mm"])), corner)
        self.assertLess(max(float(r["error_mm"]) for r in rows), 0.17)

    def testTravelAndStepLength(self):
        rows = simulate("0 90\n0 90\n\n-50 57\n50 122\n")
        self.assertEqual([r["stroke"] for r in rows if r["event"] == "start"], ["1", "2"])
        self.assertEqual(rows[1]["event"], "travel")
        for a, b in zip(rows, rows[1:]):
            lengthMm = math.hypot(float(a["x_mm"]) - float(b["x_mm"]),
                                  float(a["y_mm"]) - float(b["y_mm"]))
            self.assertLessEqual(lengthMm, 0.50002)
            if b["event"] == "draw":
                self.assertEqual(a["stroke"], b["stroke"])

    def testReachableGrid(self):
        points = "\n\n".join(f"{-50 + i * 5} {57 + j * 3.25}"
                             for i in range(21) for j in range(21))
        rows = simulate(points)
        self.assertEqual(sum(r["event"] == "start" for r in rows), 441)
        for row in rows:
            self.assertLess(float(row["error_mm"]), 0.17)

    def testRejectsBadInputs(self):
        for drawing in ["", "51 90", "0 56", "0 123", "nan 90", "10", "0 90 junk"]:
            with self.subTest(drawing=drawing), self.assertRaises(subprocess.CalledProcessError):
                simulate(drawing)
        for arg in ["nan", "inf", -1, "3us"]:
            with self.assertRaises(subprocess.CalledProcessError):
                simulate(SQUARE, arg)
        with self.assertRaises(subprocess.CalledProcessError):
            simulate(SQUARE, 10, 3000)

    def testCompensationCanHelpOrHurt(self):
        # Un carré au repos et dans chaque coin, parcouru dans les deux sens.
        for x, y in [(-20, 70), (-50, 57), (10, 57), (-50, 82), (10, 82)]:
            corners = [(x, y), (x + 40, y), (x + 40, y + 40), (x, y + 40), (x, y)]
            for points in (corners, corners[::-1]):
                drawing = "\n".join(f"{a} {b}" for a, b in points)
                for widthUs, improves in [(4, False), (8, True), (12, True), (16, True)]:
                    with self.subTest(points=points, widthUs=widthUs):
                        before = errors(drawing, widthUs, 0)
                        after = errors(drawing, widthUs, 5)
                        self.assertEqual(after[0] < before[0], improves)
                        self.assertEqual(after[1] < before[1], improves)


if __name__ == "__main__":
    unittest.main()

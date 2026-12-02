"""R149 resource measurements are reproducible and label their scope."""
from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from benchmarks.r149 import measure
from test_fnir import ROOT, SCALAR, PAIR, LOOP, compiled_ssa


class ResourceReportTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.samples = [("scalar059", compiled_ssa(SCALAR)),
                       ("pair062", compiled_ssa(PAIR)),
                       ("loop_phi", compiled_ssa(LOOP))]

    def test_size_accounting_and_exact_replay(self) -> None:
        for name, ssa in self.samples:
            item = measure.measure_one(name, ssa, trials=3)
            self.assertEqual(item["ssa_bytes"], len(ssa))
            self.assertEqual(item["container_bytes"] - item["ssa_bytes"],
                             72 + 20 * item["functions"] + 8 * item["serialized_phis"])
            self.assertGreater(item["conversion_pack_median_us"], 0)
            self.assertGreater(item["conversion_unpack_median_us"], 0)
            self.assertTrue(item["exact_replay"])

    def test_report_labels_development_python_only(self) -> None:
        report = measure.run_report(self.samples, trials=3)
        self.assertEqual(report["schema"], "kru-r149-resource-v1")
        self.assertEqual(report["measurement_scope"], "development_python_only")
        self.assertEqual([case["name"] for case in report["cases"]],
                         ["scalar059", "pair062", "loop_phi"])
        self.assertGreater(report["development_python_peak_rss_kib"], 0)
        self.assertIsNone(report["production_compiler_peak_rss_kib"])

    def test_cli_json_is_complete(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-resource-") as directory:
            output = Path(directory) / "report.json"
            process = subprocess.run([sys.executable, str(ROOT / "benchmarks/r149/measure.py"),
                                      "--trials", "3", "--json", str(output)],
                                     cwd=ROOT, capture_output=True, timeout=25)
            self.assertEqual(process.returncode, 0, process.stderr)
            report = json.loads(output.read_text())
            self.assertEqual(len(report["cases"]), 3)
            self.assertIsNone(report["production_compiler_peak_rss_kib"])


if __name__ == "__main__":
    unittest.main()

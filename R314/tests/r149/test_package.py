"""R149 private archive must preserve provenance and reproduce deterministically."""
from __future__ import annotations

import hashlib
from pathlib import Path
import tempfile
import unittest
import zipfile

from tools.development import package149


class ArchiveTests(unittest.TestCase):
    def test_manifest_archive_integrity_and_exclusions(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-pkg-") as directory:
            tmp = Path(directory)
            root = tmp / "source"
            (root / "nested").mkdir(parents=True)
            (root / "build").mkdir()
            (root / "README.md").write_text("Hello Kru\n")
            (root / "nested/runtime.S").write_bytes(b"\x90\xc3")
            (root / "build/output.txt").write_text("ephemeral")
            (root / "nested/throwaway.pyc").write_bytes(b"cached")
            output = tmp / "release.zip"
            result = package149.package_tree(root, output, "Kru-R149")
            self.assertEqual(result["manifest_entries"], 2)
            self.assertEqual(result["zip_members"], 3)
            with zipfile.ZipFile(output) as archive:
                self.assertIsNone(archive.testzip())
                names = set(archive.namelist())
                self.assertEqual(names, {"Kru-R149/README.md", "Kru-R149/nested/runtime.S",
                                         "Kru-R149/SHA256SUMS"})
                for line in archive.read("Kru-R149/SHA256SUMS").decode().splitlines():
                    digest, path = line.split(None, 1)
                    self.assertEqual(hashlib.sha256(archive.read("Kru-R149/" + path)).hexdigest(), digest)

    def test_deterministic_ignores_mtime(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-pkg-") as directory:
            tmp = Path(directory)
            root = tmp / "source"
            root.mkdir()
            path = root / "program.kru"
            path.write_text("pub fn main()->i32{ret 0}\n")
            first, second = tmp / "one.zip", tmp / "two.zip"
            package149.package_tree(root, first, "Kru-R149")
            path.touch()
            package149.package_tree(root, second, "Kru-R149")
            self.assertEqual(first.read_bytes(), second.read_bytes())

    def test_retains_diff_from_original(self) -> None:
        with tempfile.TemporaryDirectory(prefix="kru-r149-pkg-") as directory:
            tmp = Path(directory)
            root = tmp / "source"
            root.mkdir()
            (root / "old.txt").write_text("new value")
            (root / "fresh.txt").write_text("another")
            baseline = tmp / "baseline.zip"
            with zipfile.ZipFile(baseline, "w") as archive:
                archive.writestr("Kru-R148/old.txt", "old value")
            summary = package149.package_tree(root, tmp / "new.zip", "Kru-R149", baseline)
            self.assertEqual(summary["baseline_label"], "Kru-R148")
            self.assertEqual(summary["change_counts"]["modified"], 1)
            self.assertEqual(summary["change_counts"]["added"], 1)
            with zipfile.ZipFile(tmp / "new.zip") as archive:
                self.assertIn("Kru-R149/R149_FILE_CHANGES.json", archive.namelist())


if __name__ == "__main__":
    unittest.main()

#!/usr/bin/env python3
"""Build a deterministic, hash-verified private R149 archive.

Preserves all historical evidence while excluding generated build/cache files.
"""
from __future__ import annotations

import argparse
import collections
import hashlib
import json
from pathlib import Path
import stat
import zipfile


ROOT = Path(__file__).resolve().parents[2]
EXCLUDE_DIRS = {"build", "__pycache__", ".git", ".pytest_cache"}
GENERATED = {"SHA256SUMS", "R149_FILE_CHANGES.json"}
DATE = (2026, 11, 5, 0, 0, 0)


def included_files(root: Path) -> list[Path]:
    result = []
    for path in root.rglob("*"):
        rel = path.relative_to(root)
        if (EXCLUDE_DIRS.intersection(rel.parts) or path.suffix == ".pyc"
                or path.name in GENERATED):
            continue
        if path.is_symlink():
            raise ValueError(f"refuse symlink in release archive: {rel}")
        if path.is_file():
            result.append(path)
    return sorted(result, key=lambda x: x.relative_to(root).as_posix())


def _sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _baseline(archive_path: Path) -> tuple[str, dict[str, str]]:
    with zipfile.ZipFile(archive_path) as archive:
        if archive.testzip() is not None:
            raise ValueError("baseline archive failed CRC check")
        files = {}
        labels = set()
        for name in archive.namelist():
            if name.endswith("/"):
                continue
            parts = name.split("/", 1)
            if len(parts) != 2:
                raise ValueError("baseline requires one release root")
            label, rel = parts
            labels.add(label)
            if rel not in GENERATED:
                files[rel] = _sha(archive.read(name))
        if len(labels) != 1:
            raise ValueError("baseline has multiple release roots")
        return next(iter(labels)), files


def _write_member(archive: zipfile.ZipFile, archive_name: str, path: Path) -> None:
    item = zipfile.ZipInfo(archive_name, date_time=DATE)
    item.compress_type = zipfile.ZIP_DEFLATED
    item.create_system = 3
    item.external_attr = (stat.S_IFREG | (path.stat().st_mode & 0o777)) << 16
    archive.writestr(item, path.read_bytes(), compress_type=zipfile.ZIP_DEFLATED,
                     compresslevel=9)


def package_tree(root: Path, output: Path, label: str = "Kru-R149",
                 baseline_archive: Path | None = None) -> dict:
    root = root.resolve(strict=True)
    if not label or "/" in label or ".." in label:
        raise ValueError("invalid archive root label")
    files = included_files(root)
    summary: dict = {}
    if baseline_archive is not None:
        old_label, old = _baseline(baseline_archive)
        current = {p.relative_to(root).as_posix(): _sha(p.read_bytes()) for p in files}
        changes = []
        for name in sorted(set(old) | set(current)):
            before, after = old.get(name), current.get(name)
            if before == after:
                continue
            status = "added" if before is None else "removed" if after is None else "modified"
            changes.append({"path": name, "status": status,
                            "before_sha256": before, "after_sha256": after})
        counts = collections.Counter(item["status"] for item in changes)
        summary.update(baseline_label=old_label,
                       baseline_sha256=_sha(baseline_archive.read_bytes()),
                       change_counts={key: counts.get(key, 0) for key in
                                      ("added", "modified", "removed")})
        (root / "R149_FILE_CHANGES.json").write_text(json.dumps(
            {"baseline": old_label, "candidate": label,
             "baseline_sha256": summary["baseline_sha256"], "changes": changes},
            indent=2, sort_keys=True) + "\n")
        files = included_files(root) + [root / "R149_FILE_CHANGES.json"]
        files.sort(key=lambda p: p.relative_to(root).as_posix())
    manifest = "".join(_sha(p.read_bytes()) + "  " + p.relative_to(root).as_posix() + "\n"
                       for p in files)
    (root / "SHA256SUMS").write_text(manifest)
    output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(output, "w") as archive:
        for path in [*files, root / "SHA256SUMS"]:
            _write_member(archive, label + "/" + path.relative_to(root).as_posix(), path)
    with zipfile.ZipFile(output) as archive:
        if archive.testzip() is not None:
            raise ValueError("new archive failed CRC check")
        for line in archive.read(label + "/SHA256SUMS").decode().splitlines():
            digest, rel = line.split(None, 1)
            if _sha(archive.read(label + "/" + rel)) != digest:
                raise ValueError(f"manifest mismatch: {rel}")
    summary.update(bytes=output.stat().st_size,
                   sha256=_sha(output.read_bytes()),
                   manifest_entries=len(files), zip_members=len(files) + 1)
    return summary


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--output", type=Path,
                        default=ROOT.parent / "Kru-R149-Function-Local-IR.zip")
    parser.add_argument("--baseline", type=Path)
    args = parser.parse_args()
    print(json.dumps(package_tree(args.root, args.output, "Kru-R149", args.baseline),
                     indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

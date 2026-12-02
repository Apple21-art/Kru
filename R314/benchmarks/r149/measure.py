#!/usr/bin/env python3
"""Reproducible R149 developer-only IR byte/time/RSS observer.

This measures Python's in-process conversion, NOT native compiler throughput.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import platform
import resource
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.development import fnir149


def measure_one(name: str, ssa: bytes, trials: int = 15) -> dict:
    original = fnir149.parse_ssa(ssa)
    packed = fnir149.pack_ssa(ssa)
    if fnir149.unpack_ssa(packed) != ssa:
        raise AssertionError("conversion failed before measuring")
    samples_pack = []
    samples_unpack = []
    for _ in range(trials):
        start = time.perf_counter_ns()
        result = fnir149.pack_ssa(ssa)
        samples_pack.append((time.perf_counter_ns() - start) / 1000)
        start = time.perf_counter_ns()
        restored = fnir149.unpack_ssa(result)
        samples_unpack.append((time.perf_counter_ns() - start) / 1000)
        if restored != ssa:
            raise AssertionError("conversion changed a later timed sample")
    return {
        "name": name,
        "generation": original.magic.decode("ascii"),
        "functions": len(original.descriptors),
        "nodes": len(original.records),
        "serialized_phis": len(original.phis),
        "allocated_phi_type_tags": len(original.phi_tags),
        "ssa_bytes": len(ssa),
        "container_bytes": len(packed),
        "container_overhead_bytes": len(packed) - len(ssa),
        "container_to_ssa_ratio": round(len(packed) / len(ssa), 6),
        "ssa_sha256": hashlib.sha256(ssa).hexdigest(),
        "exact_replay": True,
        "conversion_pack_median_us": round(statistics.median(samples_pack), 3),
        "conversion_unpack_median_us": round(statistics.median(samples_unpack), 3),
        "trials": trials,
    }


def run_report(samples: list[tuple[str, bytes]], trials: int = 15) -> dict:
    if not 1 <= trials <= 10000:
        raise ValueError("trials must be between 1 and 10000")
    cases = [measure_one(name, ssa, trials) for name, ssa in samples]
    return {
        "schema": "kru-r149-resource-v1",
        "measurement_scope": "development_python_only",
        "host": {"arch": platform.machine(), "os": platform.system(),
                 "python": platform.python_version()},
        "cases": cases,
        "development_tool_file_bytes": (ROOT / "tools/development/fnir149.py").stat().st_size,
        "development_python_peak_rss_kib": resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
        "production_compiler_peak_rss_kib": None,
        "production_compiler_installed_delta_bytes": 0,
        "production_generated_executable_delta_bytes": 0,
        "physical_cold_cache_latency_ms": None,
        "notes": [
            "Development Python conversion is not a native first-party compiler stage.",
            "The production compiler, native objects and generated ELF code were not changed.",
            "Python peak RSS includes interpreter, fixture generation and instrumentation.",
            "In-process timing has warmed OS and Python caches; not physical cold-start.",
        ],
    }


def sample_ssa() -> list[tuple[str, bytes]]:
    result = []
    sources = (
        ("scalar059", "examples/showcase/01_mixed_integers.kru"),
        ("pair062", "tests/conformance/fixtures/l3_two_gpr_aggregate_return_r128.kru"),
        ("loop_phi", "examples/showcase/04_control_flow.kru"),
    )
    with tempfile.TemporaryDirectory(prefix="kru-r149-resources-") as directory:
        for name, source in sources:
            target = Path(directory) / (name + ".ssa")
            process = subprocess.run([str(ROOT / "kru"), "typed-ssa", str(ROOT / source),
                                      str(target)], cwd=ROOT, capture_output=True, timeout=20)
            if process.returncode:
                raise RuntimeError(f"native SSA fixture failed: {name}: {process.stderr[:300]!r}")
            result.append((name, target.read_bytes()))
    return result


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--trials", type=int, default=15)
    parser.add_argument("--json", type=Path)
    args = parser.parse_args(argv)
    report = run_report(sample_ssa(), args.trials)
    print(json.dumps(report, indent=2))
    if args.json is not None:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

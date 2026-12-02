"""Paired whole-command R229/R230 measurements on one Linux x86-64 vCPU."""
import csv
import hashlib
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
OLD = Path(os.environ["KRU_R229_ROOT"]).resolve()
NEW = Path(os.environ.get("KRU_R230_ROOT", HERE.parents[1])).resolve()
RUNNER = Path(os.environ.get("KRU_BENCH_RUNNER", HERE / "runner")).resolve()
CPU = int(os.environ.get("KRU_BENCH_CPU", min(os.sched_getaffinity(0))))
os.sched_setaffinity(0, {CPU})


def measure(cmd, output="-", count=9, expected=0):
    csv_text = subprocess.check_output([RUNNER, str(count), output, "/dev/null", *cmd],
                                       text=True, timeout=120)
    rows = [{k:int(v) for k,v in row.items()} for row in csv.DictReader(csv_text.splitlines())]
    assert len(rows) == count and {row["exit"] for row in rows} == {expected}, cmd
    return rows[1:]


def summary(rows):
    wall = sorted(row["wall_ns"] for row in rows)
    return {"p50_ms": statistics.median(wall)/1e6,
            "p95_ms": wall[(len(wall)*95+99)//100-1]/1e6,
            "maxrss_kib": max(row["maxrss_kib"] for row in rows)}


def main():
    raw, results = {}, {}
    with tempfile.TemporaryDirectory(prefix="kru-r230-bench-") as directory:
        folder = Path(directory)
        kits = (OLD, NEW)
        base = NEW / "benchmarks/r229/workloads"
        paths = {"tiny": base/"tiny.kru",
                 "loop": NEW/"tests/r228/loop_rotate.kru",
                 "syscall": NEW/"tests/r218/linux_syscall6.kru",
                 "owners": NEW/"tests/r217/two_owners_mixed16.kru",
                 "assign5300": base/"straight5300.kru",
                 "locals180": base/"pressure180.kru",
                 "locals750": base/"pressure750.kru",
                 "locals1800": base/"pressure1800.kru",
                 "kernel": base/"runtime_loop.kru"}
        for label in ("byte_sum", "byte_fill", "byte_copy"):
            paths[label] = HERE / f"workloads/{label}.kru"
        jobs = [(label,"direct") for label in paths]
        for op in ("wide-build", "build", "fast-build"):
            jobs.extend((label,op) for label in ("tiny","loop","syscall","locals750"))
        jobs.extend((label,"strict") for label in ("locals750","locals1800"))
        jobs.extend((label,"runtime") for label in ("kernel","byte_sum","byte_fill","byte_copy"))
        for name,path in jobs:
            key = f"{name}/{path}"
            rows = [[],[]]
            files = [folder/"r229",folder/"r230"]
            status = {"kernel":44,"byte_sum":196,"byte_fill":226,"byte_copy":226}.get(name,0)
            for batch in range(5):
                for i in ((0,1) if batch%2==0 else (1,0)):
                    kit, output = kits[i], files[i]
                    source = paths[name]
                    if path == "runtime":
                        output.unlink(missing_ok=True)
                        subprocess.run([kit/"kru-wide180", source, output], check=True)
                        rows[i].extend(measure([output], expected=status))
                    elif path in ("direct","strict"):
                        flags = ["--ssa-cfg"] if path == "strict" else []
                        rows[i].extend(measure([kit/"kru-wide180", source, output, *flags], output))
                    else:
                        rows[i].extend(measure([kit/"kru", path, source, output], output))
            raw[key] = rows
            results[key] = [dict(summary(row), elf_bytes=file.stat().st_size) for row,file in zip(rows,files)]
            print(key, results[key], flush=True)
    host = next(line.split(":",1)[1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines()
                if line.startswith("model name"))
    hashes = [{name:hashlib.sha256((kit/name).read_bytes()).hexdigest()
               for name in ("kru","kru-wide180")} for kit in (OLD,NEW)]
    (HERE/"results.json").write_text(json.dumps(dict(cpu=CPU,cpu_model=host,hashes=hashes,
                                                     raw=raw,summary=results),indent=2)+"\n")


if __name__ == "__main__":
    main()

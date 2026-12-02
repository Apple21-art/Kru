"""Paired whole-command timings for R228 and R229, with exit status and ELF sizes."""
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile

here = Path(__file__).resolve().parent
old = Path(os.environ["KRU_R228_ROOT"]).resolve()
new = Path(os.environ.get("KRU_R229_ROOT", here.parents[1])).resolve()
runner = Path(os.environ.get("KRU_BENCH_RUNNER", here/"runner")).resolve()
cpu = min(os.sched_getaffinity(0))
os.sched_setaffinity(0, {cpu})

cases = {
    "tiny": here/"workloads/tiny.kru",
    "join": old/"tests/r226/same_join_dynamic_eq.kru",
    "loop": old/"tests/r228/loop_rotate.kru",
    "syscall": old/"tests/r218/linux_syscall6.kru",
    "owners": old/"tests/r217/two_owners_mixed16.kru",
    "kernel": here/"workloads/runtime_loop.kru",
    **{n: here/f"workloads/{n}.kru" for n in ("straight5300", "pressure180", "pressure750", "pressure1800")}
}


def measure(cmd, output, n, expected=0, stdin="/dev/null"):
    text = subprocess.check_output([runner, str(n), str(output), stdin, *map(str,cmd)],
                                   text=True, timeout=120)
    rows = [{name:int(value) for name,value in row.items()} for row in csv.DictReader(io.StringIO(text))]
    assert len(rows) == n and {r["exit"] for r in rows} == {expected}, (cmd, rows)
    return rows


def stats(rows):
    wall = sorted(r["wall_ns"] for r in rows)
    return dict(p50_ms=statistics.median(wall)/1e6,
                p95_ms=wall[(len(wall)*95+99)//100-1]/1e6,
                rss_max_kib=max(r["maxrss_kib"] for r in rows))


def main():
    rows, results = {}, {}
    with tempfile.TemporaryDirectory(prefix="kru-r229-bench-") as folder:
        t = Path(folder)
        out = t/"sample"
        jobs = [(name, "direct") for name in cases]
        jobs.extend((name, path) for name in ("tiny", "loop", "syscall", "owners", "pressure750")
                    for path in ("wide-build", "build"))
        jobs.extend((name, "strict") for name in ("pressure750", "pressure1800"))
        jobs.append(("kernel", "runtime"))
        for name, path in jobs:
            key = f"{name}/{path}"
            rows[key] = [[],[]]
            sizes = [None, None]
            for round_no in range(5):
                for i in ([0,1] if round_no%2==0 else [1,0]):
                    kit=(old,new)[i]
                    src=cases[name]
                    if path == "runtime":
                        out.unlink(missing_ok=True)
                        subprocess.run([kit/"kru-wide180",src,out],check=True)
                        sizes[i] = out.stat().st_size
                        batch=measure([out],"-",9,44)
                    else:
                        if path in ("direct", "strict"):
                            cmd=[kit/"kru-wide180",src,out]
                            if path == "strict":
                                cmd.append("--ssa-cfg")
                        else:
                            cmd=[kit/"kru",path,src,out]
                        expected=2 if path=="strict" and i==0 else 0
                        batch=measure(cmd,out,9,expected)
                        sizes[i]=out.stat().st_size if out.exists() else None
                    rows[key][i].extend(batch[1:])
            results[key] = [dict(**stats(r),elf_bytes=sizes[i], exit=r[0]["exit"]) for i,r in enumerate(rows[key])]
            print(key,results[key],flush=True)
    report=dict(cpu=cpu, cpu_model=next(line.split(":",1)[1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines() if line.startswith("model name")),
                hashes={str(n): {k:hashlib.sha256((p/k).read_bytes()).hexdigest() for k in ("kru","kru-wide180")} for n,p in ((228,old),(229,new))},
                raw=rows, summary=results)
    (here/"results.json").write_text(json.dumps(report,indent=2)+"\n")


if __name__ == "__main__":
    main()

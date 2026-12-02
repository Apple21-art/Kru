"""Measure the per-module compiler cost of the bounded evaluation budget."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import struct
import subprocess
import sys
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"tests/r308"))
from test_limits import CLI, PREVIOUS, checked, leaf, near_cap


def main(wd,rounds):
    cpu=min(os.sched_getaffinity(0))
    os.sched_setaffinity(0,{cpu})
    rng=random.Random(308155)
    probe=wd/"probe"
    obj=wd/"probe.o"
    budgets={"KRU_MAX_FUNCTIONS":4096,"KRU_MAX_INPUT_MIB":4,"KRU_MAX_OUTPUT_MIB":8,
             "KRU_MAX_STRING_BYTES":32778,"KRU_MAX_LOCALS":4096,"KRU_SSA_BUDGET_KIB":16384,
             "KRU_SSA_NODES":131072,"KRU_SSA_EDGES":524288,"C303_TEST_FUNCTION_MAP":1}
    defs=[arg for k,v in budgets.items() for arg in ("--defsym",f"{k}={v}")]
    checked(["as","--64",*defs,"-I",ROOT,"-o",obj,ROOT/"compiler/machine/wide179.S"])
    checked(["ld","-s","-pie","--no-dynamic-linker","--build-id=none","-z","noexecstack","-o",probe,obj])
    rss=wd/"rss"
    checked([os.getenv("KRU_BENCH_GCC","gcc"),"-O2",ROOT/"benchmarks/r296/measure_child.c","-o",rss])
    routes={"r307":PREVIOUS,"r308":CLI}
    cases={}
    for count in (1,16,64,256,1024):
        src=wd/f"{count}.ir"
        src.write_bytes(near_cap(count,0))
        data={r:{"times_ms":[],"peak_rss_kib":[]} for r in routes}
        images={}
        for iteration in range(rounds+1):
            order=list(routes)
            rng.shuffle(order)
            for label in order:
                out=wd/"program"
                start=time.perf_counter_ns()
                r=subprocess.run([routes[label],"cfg-native",src,out],capture_output=True,timeout=60)
                elapsed=time.perf_counter_ns()-start
                assert (r.returncode,r.stdout,r.stderr)==(0,b"",b"")
                if iteration:
                    data[label]["times_ms"].append(elapsed/1e6)
                image=out.read_bytes()
                digest=hashlib.sha256(image).hexdigest()
                if label not in images:
                    _,oracle=leaf(1,"weighted")
                    for n in (0,17,32,255):
                        r=subprocess.run([out],input=bytes([n]),capture_output=True,timeout=3)
                        assert (r.returncode,r.stdout,r.stderr)==(19,oracle(n).to_bytes(4,"little"),b"")
                    images[label]=digest
                    data[label].update(elf_bytes=len(image),sha256=digest)
                assert digest==images[label]
                out.unlink()
        for label,tool in routes.items():
            for _ in range(3):
                out=wd/"rss.elf"
                data[label]["peak_rss_kib"].append(int(checked([rss,tool,"cfg-native",src,out])))
                assert hashlib.sha256(out.read_bytes()).hexdigest()==images[label]
                out.unlink()
        out=wd/"map.elf"
        rows=list(struct.iter_unpack("<II",checked([probe,src,out,"--cfg-native"])))
        blob=out.read_bytes()
        assert hashlib.sha256(blob).hexdigest()==images["r308"]
        selected=sum(blob[o:o+5]==bytes.fromhex("83ff1f0f87") for o,_ in rows[1:1+count])
        out.unlink()
        for row in data.values():
            row["median_compile_ms"]=statistics.median(row["times_ms"])
            row["median_peak_kib"]=statistics.median(row["peak_rss_kib"])
        cases[str(count)]={"ir_bytes":src.stat().st_size,"lookup_candidates":count,"selected_tables":selected,"routes":data}
    return {"pinned_cpu":cpu,"rounds":rounds,"cases":cases,"scope":"Warm typed IR32-to-ELF build of a family of otherwise eligible loops. Same two support functions, one executed leaf, remaining definitions retained in each module. Time from launch to exit, interleaved routes, output removed between runs. RSS is the median of three separately instrumented builds using a native wait4 helper. It is the per-process high-water observation in KiB, not a sum across the compiler process tree."}


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--rounds",type=int,default=11)
    args=parser.parse_args()
    if args.rounds<1:
        parser.error("positive rounds required")
    with tempfile.TemporaryDirectory(prefix="kru308-scaling-") as tmp:
        report=main(Path(tmp),args.rounds)
    args.output.write_text(json.dumps(report,indent=2)+"\n")

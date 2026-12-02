"""Time compact-linked C controls on the same R309 checksum workload."""
from pathlib import Path
import argparse
import json
import os
import random
import statistics
import subprocess
import tempfile

from capacity import ROOT, run


def compare(reference, wd, rounds):
    os.sched_setaffinity(0,{reference['cpu']})
    asm=wd/"crt.S"; asm.write_text(reference["startup_assembly"]);obj=wd/"crt.o"
    subprocess.run(["as","--64","-o",obj,asm],check=True)
    gcc=os.getenv("KRU_BENCH_GCC","gcc");clang=os.getenv("KRU_BENCH_CLANG","clang")
    policy=ROOT/"benchmarks/r303/compact.ld"
    extra=["-ffunction-sections","-fdata-sections","-Wl,--gc-sections,-z,nosectionheader",f"-Wl,-T,{policy}"]
    rng=random.Random(30972)
    result={"rounds":rounds,"cpu":reference['cpu'],"linker_script":policy.read_text(),"extra_flags":extra,"cases":{}}
    for n,case in reference['cases'].items():
        c=wd/"kernel.c";c.write_text(case['c_source'])
        cmds={label+'-'+opt:[cc,*reference['c_flags'][1:],'-'+opt,*extra,c,obj,'-o',wd/(label+'-'+opt)]
              for label,cc in (('gcc',gcc),('clang',clang)) for opt in ('O3','Oz')}
        rows={route:{"compile_ms":[],"runtime_ms":[]} for route in cmds}
        for i in range(rounds+1):
            order=list(cmds);rng.shuffle(order)
            for label in order:
                r,ct=run(cmds[label]);assert r.returncode==0,(label,r.stderr)
                exe=wd/label; r,rt=run([exe]);assert r.returncode==19 and not r.stderr,(label,r)
                if i==0:
                    r,_=run([exe,"x"]);assert r.returncode==19 and not r.stderr
                    rows[label]["elf_bytes"]=exe.stat().st_size
                else:
                    rows[label]["compile_ms"].append(ct);rows[label]["runtime_ms"].append(rt)
                exe.unlink()
        for v in rows.values():
            v["median_compile_ms"]=statistics.median(v["compile_ms"])
            v["median_runtime_ms"]=statistics.median(v["runtime_ms"])
        result["cases"][n]=rows
    return result


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('reference',type=Path);p.add_argument('output',type=Path)
    p.add_argument('--rounds',type=int,default=21)
    args=p.parse_args()
    with tempfile.TemporaryDirectory(prefix='kru-compact-') as tmp:
        result=compare(json.loads(args.reference.read_text()),Path(tmp),args.rounds)
    args.output.write_text(json.dumps(result,indent=2)+"\n")

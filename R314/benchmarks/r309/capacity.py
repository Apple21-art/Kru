"""Pinned, interleaved, checksum-verified source-to-static-ELF comparison."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import platform
import random
import statistics
import subprocess
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
MASK=(1<<32)-1
ITERATIONS=8192


def make(n):
    rng=random.Random(30971)
    words=[rng.randint(3,16000) for _ in range(n)]
    answers=[]
    for argc in (1,2):
        x=argc
        for i in range(ITERATIONS):
            y=x
            for c in words:
                y=((y^c)+x)&MASK
            x=(y^(i+7))&MASK
        answers.append(x)
    a,b=answers
    kru="fn work(x:u32)->u32{var y:=x;\n"+"".join(f"y=(y^{v}u32)+x;\n" for v in words)+"ret y;}\n"
    kru+=f"""pub fn main(n:i32)->i32{{var x:=cast<u32>(n);var i:=0u32;
while i<{ITERATIONS}u32{{x=work(x)^(i+7u32);i+=1u32;}}
if n==1{{assert_equal(x,{a}u32);ret 19;}}assert_equal(x,{b}u32);ret 19;}}"""
    csrc="typedef unsigned int u32;\n__attribute__((noinline)) static u32 work(u32 x){u32 y=x;\n"
    csrc+="".join(f"y=(y^{v}u)+x;\n" for v in words)+"return y;}\n"
    csrc+=f"""int entry(int n){{u32 x=(u32)n;for(u32 i=0;i<{ITERATIONS}u;i++)x=work(x)^(i+7u);
return x==(n==1?{a}u:{b}u)?19:101;}}
"""
    return kru,csrc,answers


def run(argv):
    start=time.perf_counter_ns()
    r=subprocess.run(argv,capture_output=True,timeout=30)
    return r,(time.perf_counter_ns()-start)/1e6


def main(w, baseline, rounds):
    allowed=sorted(os.sched_getaffinity(0));cpu=allowed[-1];os.sched_setaffinity(0,{cpu})
    gcc=os.getenv("KRU_BENCH_GCC","gcc");clang=os.getenv("KRU_BENCH_CLANG","clang")
    flags=["-O3","-march=x86-64","-mtune=generic","-ffreestanding","-fno-stack-protector",
           "-fno-asynchronous-unwind-tables","-nostdlib","-static","-no-pie","-Wl,--build-id=none,-z,noexecstack","-s"]
    start=w/"start.S"
    start.write_text('.text\n.globl _start\n_start:\nmov (%rsp),%edi\ncall entry\nmov %eax,%edi\nmov $60,%eax\nsyscall\n.section .note.GNU-stack,"",@progbits\n')
    # Pre-assemble identical process startup once, outside timed compilations.
    stub=w/"crt.o";subprocess.run(["as","--64","-o",stub,start],check=True)
    meter=w/"meter";subprocess.run([gcc,ROOT/"benchmarks/r296/measure_child.c","-O2","-o",meter],check=True)
    bins={"r308":baseline/"kru","r309":ROOT/"kru","gcc":gcc,"clang":clang}
    models=[line.split(":",1)[1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines() if line.startswith("model name")]
    report={"cpu":cpu,"cpu_model":models[0],"kernel":platform.release(),"rounds":rounds,
            "versions":{n:run([b,"--version"])[0].stdout.decode().splitlines()[0] for n,b in bins.items()},
            "iterations":ITERATIONS,"c_flags":flags,"startup_assembly":start.read_text(),
            "scope":"Warm source to stripped static ELF. Whole-process wall time includes launch. One pinned Linux CPU. Two independent full-word checksums, argc=1 and 2. C uses one noinline function and the same freestanding startup. Peak RSS is a separate wait4 per-process high-water sample in KiB. Compile times include compiler and linker. Raw observations included.",
            "cases":{}}
    rng=random.Random(309503)
    for n in (8,64,92):
        kru,csrc,answers=make(n)
        ks=w/"bench.kru";cs=w/"bench.c";ks.write_text(kru);cs.write_text(csrc)
        cmds={label:([cc,"build",ks,w/label] if label.startswith("r") else [cc,*flags,cs,stub,"-o",w/label]) for label,cc in bins.items()}
        data={label:{"compile_ms":[],"runtime_ms":[]} for label in cmds}
        active=[]
        for label,cmd in cmds.items():
            rr,_=run(cmd);row=data[label]
            if rr.returncode:
                assert label=="r308" and rr.returncode>0 and not (w/label).exists(),(label,n,rr)
                row.update(status="rejected",diagnostic=rr.stderr.decode().strip());continue
            active.append(label)
            for args in ([],["x"]):
                trial,_=run([w/label,*args]);assert (trial.returncode,trial.stdout,trial.stderr)==(19,b"",b""),(label,n,trial)
            image=(w/label).read_bytes();(w/label).unlink()
            row.update(status="passed",elf_bytes=len(image),sha256=hashlib.sha256(image).hexdigest())
            mem=[]
            for _ in range(3):
                r,_=run([meter,*cmd]);assert r.returncode==0,(label,r);mem.append(int(r.stdout));(w/label).unlink()
            row["compile_peak_kib"]=mem
        for rep in range(rounds):
            rng.shuffle(active)
            for label in active:
                r,ct=run(cmds[label]);assert r.returncode==0,(label,r)
                r,rt=run([w/label]);assert r.returncode==19,(label,r)
                assert hashlib.sha256((w/label).read_bytes()).hexdigest()==data[label]["sha256"]
                (w/label).unlink()
                data[label]["compile_ms"].append(ct);data[label]["runtime_ms"].append(rt)
        for row in data.values():
            if row["status"]=="passed":
                row.update(median_compile_ms=statistics.median(row["compile_ms"]),median_runtime_ms=statistics.median(row["runtime_ms"]))
        report["cases"][str(n)]={"kru_source":kru,"c_source":csrc,"expected_u32":answers,"routes":data}
    return report


if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--baseline",type=Path,required=True)
    ap.add_argument("--rounds",type=int,default=31)
    ap.add_argument("--output",type=Path,required=True)
    args=ap.parse_args()
    if args.rounds<1:ap.error("rounds must be positive")
    with tempfile.TemporaryDirectory(prefix="kru309-bench-") as folder:
        report=main(Path(folder),args.baseline.resolve(),args.rounds)
    args.output.write_text(json.dumps(report,indent=2)+"\n")

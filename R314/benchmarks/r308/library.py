"""Measure programs using the public standard-library operations."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import subprocess
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
MASK=(1<<64)-1
COUNT=131072
CASES={"fib_small":(0,16),"fib_large":(64,30),"fib_domain":(0,94),"bitlen64":(0,0)}
VALUES=[0,1]
for _ in range(2,94):
    VALUES.append(VALUES[-1]+VALUES[-2])


def source(case,start,span):
    bits=case=="bitlen64"
    module="u64::bitops::bitlen" if bits else "disc160::comb"
    operation="cast<u64>(lib(n))" if bits else "lib::fibonacci(n)"
    index="x" if bits else f"{start}u64+x%{span}u64"
    x=7
    for _ in range(COUNT):
        value=x.bit_length() if bits else VALUES[start+x%span]
        x=((x*6364136223846793005+1442695040888963407)^value)&MASK
    kru=f"""use std::math::{module} as lib;
pub fn main()->i32{{var x:=7u64;for i in 0..{COUNT}{{let n:={index};
let v:={operation};x=(x*6364136223846793005u64+1442695040888963407u64)^v;}}
assert_equal(x,{x}u64);ret 19;}}"""
    cmain=f"""int main(void){{init();uint64_t x=7;for(unsigned i=0;i<{COUNT};i++){{
uint64_t n={'x' if bits else f'{start}u+x%{span}u'};uint64_t v=lib(n);
x=(x*UINT64_C(6364136223846793005)+UINT64_C(1442695040888963407))^v;}}
finish();return x==UINT64_C({x})?19:1;}}"""
    return kru,cmain,x


def execute(cmd,expected=0,**kw):
    env=dict(os.environ)
    env.pop("KRU_DEV_STDLIB",None)
    r=subprocess.run(cmd,capture_output=True,env=env,timeout=60,**kw)
    if r.returncode!=expected or r.stderr:
        raise RuntimeError((cmd,r.returncode,r.stderr[:600]))
    return r.stdout


def bench(wd,baseline,rounds):
    cpu=min(os.sched_getaffinity(0))
    os.sched_setaffinity(0,{cpu})
    gcc=os.getenv("KRU_BENCH_GCC","gcc")
    clang=os.getenv("KRU_BENCH_CLANG","clang")
    rng=random.Random(3089117)
    roots={"r307":baseline,"r308":ROOT}
    bins={k:str(v/"kru") for k,v in roots.items()}
    opts=["-O3","-march=x86-64","-mtune=generic"]
    report={"cpu":cpu,"rounds":rounds,"calls_per_process":COUNT,
            "scope":"Warm whole-process timings of deterministic checksum programs. Kru links imported library code. GCC and Clang see reference C with native bit length or a complete constant Fibonacci table. GMP uses mpz_fib_ui and one reused mpz result. The GMP process includes initialization and cleanup. The native R307 resolver was invoked with the physical installation root before compiling its exact expanded source, since its published generation link prevents ordinary imports.",
            "versions":{k:execute([v,"--version"]).decode().splitlines()[0] for k,v in dict(bins,gcc=gcc,clang=clang).items()},"cases":{}}
    for case,(start,span) in CASES.items():
        folder=wd/case
        folder.mkdir()
        code,cmain,want=source(case,start,span)
        src=folder/"input.kru"
        src.write_text(code)
        exes={}
        oldflat=folder/"old-flat.kru"
        oldflat.write_bytes(execute([baseline/"compiler/prebuilt/kru-resolver165.elf",baseline,src]))
        for label,tool in bins.items():
            out=folder/label
            execute([tool,"build",oldflat if label=="r307" else src,out])
            exes[label]=out
        header="#include <stdint.h>\n"
        empty="static void init(void){} static void finish(void){}\n"
        if case=="bitlen64":
            reference="static uint64_t lib(uint64_t x){return x ? 64-__builtin_clzll(x) : 0;}\n"
        else:
            reference="static const uint64_t values[]={"+",".join(f"UINT64_C({i})" for i in VALUES)+"};\nstatic uint64_t lib(uint64_t n){return n<94?values[n]:0;}\n"
        ref=folder/"reference.c"
        ref.write_text(header+empty+reference+cmain)
        for label,cc in (("gcc",gcc),("clang",clang)):
            out=folder/label
            execute([cc,*opts,ref,"-o",out])
            exes[label]=out
        if case!="bitlen64":
            special=folder/"gmp.c"
            special.write_text(header+"#include <gmp.h>\nstatic mpz_t val;static void init(void){mpz_init2(val,128);}static void finish(void){mpz_clear(val);}\nstatic uint64_t lib(uint64_t n){mpz_fib_ui(val,n);return mpz_get_ui(val);}\n"+cmain)
            out=folder/"gmp"
            execute([gcc,*opts,special,"-lgmp","-o",out])
            exes["gmp"]=out
        times={r:[] for r in exes}
        for rep in range(rounds+1):
            order=list(exes)
            rng.shuffle(order)
            for label in order:
                tic=time.perf_counter_ns()
                execute([exes[label]],19)
                elapsed=time.perf_counter_ns()-tic
                if rep:
                    times[label].append(elapsed/1e6)
        report["cases"][case]={"source":code,"c_control":ref.read_text(),"checksum":want,"compiler_flags":opts,
                               "rows":{r:{"median_ms":statistics.median(v),"raw_ms":v,"elf_bytes":exes[r].stat().st_size,
                                           "sha256":hashlib.sha256(exes[r].read_bytes()).hexdigest()} for r,v in times.items()}}
    return report


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline-kit",type=Path,required=True,help="extracted R307 directory")
    parser.add_argument("--rounds",type=int,default=21)
    parser.add_argument("--output",type=Path,required=True)
    args=parser.parse_args()
    if args.rounds<1:
        parser.error("positive round count required")
    with tempfile.TemporaryDirectory(prefix="kru308-libraries-") as tmp:
        result=bench(Path(tmp),args.baseline_kit.resolve(),args.rounds)
    args.output.write_text(json.dumps(result,indent=2)+"\n")

"""Freestanding fixed-array benchmark, including startup and full output verification."""
import argparse
import json
import os
from pathlib import Path
import platform
import random
import statistics
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"tests/r303"))
from test_calls import chunks

def run(args,status=0,data=b""):
    p=subprocess.run(args,input=data,capture_output=True,timeout=60)
    assert p.returncode==status,(args,p.returncode,p.stderr)
    return p.stdout

def oracle(seed):
    a=[17,29,41,53]
    for i in range(500000):
        j=(i+seed)&3
        a[j]=(a[j]+a[(j+1)&3]+i)&65535
    return (sum(x*k for x,k in zip(a,[1,3,5,7]))&65535).to_bytes(2,"little")

def measure(w,rounds):
    cpu=max(os.sched_getaffinity(0));os.sched_setaffinity(0,{cpu})
    cc=os.getenv("KRU_BENCH_GCC","gcc");clang=os.getenv("KRU_BENCH_CLANG","clang")
    crt=w/"start.S";crt.write_text(".text\n.globl _start\n_start:\n call main\n mov %eax,%edi\n mov $60,%eax\n syscall\n.section .note.GNU-stack,\"\",@progbits\n")
    startup=w/"start.o";run(["as","--64",crt,"-o",startup])
    timer=w/"timer";meter=w/"rss"
    run([cc,"-O2",ROOT/"benchmarks/r310/time_child.c","-o",timer])
    run([cc,"-O2",ROOT/"benchmarks/r296/measure_child.c","-o",meter])
    here=Path(__file__).resolve().parent
    flags=["-O3","-march=x86-64","-mtune=generic","-ffreestanding","-fno-stack-protector","-fno-asynchronous-unwind-tables","-ffunction-sections","-fdata-sections","-nostdlib","-fno-pie","-static","-s","-Wl,--build-id=none,--gc-sections,-z,nosectionheader,-z,noexecstack","-Wl,-T,"+str(ROOT/"benchmarks/r303/compact.ld")]
    cli=ROOT/"kru";src=here/"index.kru"
    rows={};commands={};seeds=(0,1,2,3,255);expected={i:oracle(i) for i in seeds}
    for name in ("cfg-native","stack-only","wide-native","gcc","clang"):
        out=w/name
        if name in ("gcc","clang"):
            cmd=[cc if name=="gcc" else clang,*flags,startup,here/"index.c","-o",out]
        else:
            cmd=[cli,"wide-native" if name=="wide-native" else "cfg-native",src,out]
            if name=="stack-only":cmd+=["--stack-only"]
        run(cmd);commands[name]=cmd
        for seed in seeds:assert run([out],19,bytes([seed]))==expected[seed]
        rows[name]={"elf_bytes":out.stat().st_size,"runtime_ms":[],"compile_ms":[],"compiler_rss_kib":[]}
        if name in ("cfg-native","stack-only"):
            alloc=w/"alloc"
            run([cli,"emit-cfg-alloc",src,alloc,*cmd[4:]])
            raw_alloc=alloc.read_bytes()
            report=chunks(raw_alloc,3)[0][2] if raw_alloc.startswith(b"KSMD303!") else raw_alloc
            assert report.startswith(b"KREG295!")
            rows[name]["frame_bytes"]=struct.unpack_from("<I",report,32)[0];alloc.unlink()
    rng=random.Random(314)
    for i in range(rounds):
        order=list(rows);rng.shuffle(order)
        for name in order:
            out=w/name;cmd=commands[name];row=rows[name]
            seed=seeds[i%len(seeds)];raw=run([timer,out],19,bytes([seed]))
            assert raw[:2]==expected[seed]
            row["runtime_ms"].append(int(raw[2:])/1e6)
            out.unlink();row["compile_ms"].append(int(run([timer,*cmd]))/1e6)
            out.unlink();row["compiler_rss_kib"].append(int(run([meter,*cmd])))
    for row in rows.values():
        for k in ("runtime_ms","compile_ms","compiler_rss_kib"):row["median_"+k]=statistics.median(row[k])
    return {"cpu":next(s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),
            "affinity_cpu":cpu,"kernel":platform.release(),"rounds":rounds,"iteration_count":500000,"seeds":seeds,
            "gcc":run([cc,"--version"]).decode().splitlines()[0],"clang":run([clang,"--version"]).decode().splitlines()[0],
            "flags":flags,"scope":"Native Linux x86-64. Process startup included. The C entry object was preassembled. Compiler peak RSS is the kernel wait4 reading for the driver child and its waited-for descendants. Measurements are workload- and host-specific.","results":rows}

if __name__=="__main__":
    ap=argparse.ArgumentParser();ap.add_argument("--rounds",type=int,default=15);args=ap.parse_args()
    with tempfile.TemporaryDirectory() as tmp:print(json.dumps(measure(Path(tmp),args.rounds),indent=2))

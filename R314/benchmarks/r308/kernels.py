"""Hot function comparisons with equal lookup algorithms and GMP exact Fibonacci."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import struct
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"benchmarks/r307"))
import kernel
from test_recurrence import CLI, checked, compile_file, probe_compiler


def build_case(directory, name, probe, gcc, clang, rounds):
    weighted = name == "weighted64"
    p,q,a0,b0 = (5,3,7,20) if weighted else (1,1,0,1)
    src = f"""fn seq(n:u64)->u64{{var a:u64={a0};var b:u64={b0};var i:u64=0;
    while i<n{{let t:u64={p}*b+{q}*a;a=b;b=t;i=i+1;}}ret a;}}
    fn main()->i32{{if seq(17)==0{{ret 0;}}ret 19;}}"""
    c = f"""#include <stdint.h>
uint64_t sequence(uint64_t n){{uint64_t a={a0},b={b0};for(uint64_t i=0;i<n;i++){{uint64_t t={p}*b+{q}*a;a=b;b=t;}}return a;}}"""
    # Use unbounded Python arithmetic. All Fibonacci inputs here fit in uint64.
    words = [a0,b0]
    for _ in range(2,94):
        words.append(p*words[-1]+q*words[-2])
    mask = (1<<64)-1
    words = [x & mask for x in words]
    table = ",".join(f"UINT64_C({x})" for x in words[:32])
    # Use the smallest lossless type, including the same cutoff as Kru.
    bits=next(k for k in (8,16,32,64) if max(words[:32]) < 1<<k)
    explicit = c.replace("uint64_t a=",f"static const uint{bits}_t table[32]={{{table}}};if(n<32)return table[n];uint64_t a=")
    gmp = """#include <gmp.h>
#include <stdint.h>
static mpz_t value;
__attribute__((constructor)) static void init_value(void){mpz_init2(value, 128);}
__attribute__((destructor)) static void clear_value(void){mpz_clear(value);}
uint64_t sequence(uint64_t n){mpz_fib_ui(value,(unsigned long)n);return mpz_get_ui(value);}
"""
    wd = directory/name
    wd.mkdir()
    source = wd/"input.kru"
    source.write_text(src)
    ir = wd/"input.ir"
    compile_file(CLI,"emit-ir32",source,ir)
    image = wd/"production"
    blob = compile_file(CLI,"cfg-native",source,image)
    mapped = wd/"mapped"
    rows = list(struct.iter_unpack("<II",checked([probe,ir,mapped,"--cfg-native"])))
    assert blob == mapped.read_bytes()
    off, length = rows[1]
    old = next((ROOT/".kru-releases").glob("r307-*"))/"kru"
    previous=wd/"previous"
    prev_bytes=compile_file(old,"cfg-native",source,previous)
    # The leaf is last; the entire unchanged caller is a separate cross-check
    # on its offset. Calls use no other helper and the lookup starts here.
    assert len(rows)==2 and blob[176:off]==prev_bytes[176:off]
    assert off+length==len(blob)
    sources = {}
    for route, exe, size in (("kru",image,length),("r307",previous,len(prev_bytes)-off)):
        asm=wd/(route+".S")
        asm.write_text(f'.text\n.globl sequence\n.type sequence,@function\nsequence:\n.incbin "{exe}",{off},{size}\n.size sequence,.-sequence\n.section .note.GNU-stack,"",@progbits\n')
        sources[route]=(gcc,asm)
    for name_,code in (("iter",c),("table",explicit)):
        file=wd/(name_+".c")
        file.write_text(code)
        for route,tool in (("gcc",gcc),("clang",clang)):
            sources[route+"-"+name_]=(tool,file)
    if not weighted:
        file=wd/"gmp.c"
        file.write_text(gmp)
        sources["gmp"]=(gcc,file)
    flags=["-O3","-march=x86-64","-mtune=generic","-fno-lto"]
    host=wd/"host.c"
    host.write_text(kernel.HOST.replace("TYPE","uint64_t"))
    checked([gcc,*flags,"-c",host,"-o",wd/"host.o"])
    for route,(tool,source_file) in sources.items():
        obj=wd/(route+".o")
        checked([tool,*flags,"-c",source_file,"-o",obj])
        libs=["-lgmp"] if route=="gmp" else []
        checked([gcc,wd/"host.o",obj,*libs,"-o",wd/route])
    case={"kru_source":src,"c_source":c,"matched_c_source":explicit,"compiler_flags":flags,
          "production_image_sha256":hashlib.sha256(blob).hexdigest(),"domains":{}}
    if not weighted:
        case["gmp_source"]=gmp
    for domain,start,end in (("hits",0,32),("mixed",16,48),("misses",32,94)):
        rng=random.Random(308+start)
        inputs=[i%(end-start)+start for i in range(2048)]
        rng.shuffle(inputs)
        want=[words[n] for n in inputs]
        binary=struct.pack("<4096Q",*inputs,*want)
        expected=(16*sum(want)) & mask
        times={route:[] for route in sources}
        for i in range(rounds+1):
            order=list(sources)
            rng.shuffle(order)
            for route in order:
                elapsed,total=struct.unpack("<QQ",checked([wd/route],data=binary))
                assert expected==total and elapsed>0,(domain,route)
                if i:
                    times[route].append(elapsed/32768)
        case["domains"][domain]={"interval_inclusive":[start,end-1],"sha256_inputs_outputs":hashlib.sha256(binary).hexdigest(),
                                   "ns_per_call":times,"median_ns_per_call":{k:statistics.median(v) for k,v in times.items()}}
    return case


def main(wd, rounds):
    cpu=min(os.sched_getaffinity(0))
    os.sched_setaffinity(0,{cpu})
    gcc=os.getenv("KRU_BENCH_GCC","gcc")
    clang=os.getenv("KRU_BENCH_CLANG","clang")
    probe=probe_compiler(wd)
    version=wd/"gmp-version.c"
    version.write_text('#include <stdio.h>\n#include <gmp.h>\nint main(void){puts(gmp_version);}\n')
    checked([gcc,version,"-lgmp","-o",wd/"gmp-version"])
    report={"logical_cpu":cpu,"rounds":rounds,"calls_per_region":32768,"clock":"CLOCK_MONOTONIC",
            "gmp":checked([wd/"gmp-version"]).decode().strip(),
            "versions":{key:checked([tool,"--version"]).decode().splitlines()[0] for key,tool in (("gcc",gcc),("clang",clang),("kru",CLI))},
            "scope":"One common separately compiled caller, 2048 full-word oracle checks before timing in every process, 16 passes per timed batch. GMP result object reused; initialization and teardown outside clock. Exact Fibonacci inputs 0..93. Weighted arithmetic is modulo 2^64.",
            "cases":{}}
    for name in ("weighted64","fibonacci64"):
        report["cases"][name]=build_case(wd,name,probe,gcc,clang,rounds)
    return report


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--rounds",type=int,default=31)
    args=parser.parse_args()
    if args.rounds<1:
        parser.error("positive rounds required")
    with tempfile.TemporaryDirectory(prefix="kru308-kernels-") as tmp:
        report=main(Path(tmp),args.rounds)
    args.output.write_text(json.dumps(report,indent=2)+"\n")

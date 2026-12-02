#!/usr/bin/env python3
"""R63 kernel study: old/new native Kru backends against GCC/Clang -O2.

Uses the exact same C-equivalent loop and seed. Runs functions in-process,
not CLI-startup benchmarks. Host C compilers are comparison oracles only.
"""
import argparse
import ctypes as C
import json
import mmap
from pathlib import Path
import shutil
import statistics
import struct
import subprocess
import tempfile
import time
import zipfile

ROOT=Path(__file__).resolve().parents[1]
NEW=ROOT/'build/bootstrap/kru-machine37.elf'
CASES={'div7':('/','7'), 'rem10':('%','10'), 'div1000':('/','1000'), 'rem65537':('%','65537')}
MASK=(1<<64)-1

def source(op,d):
    return (f'pub fn main(x:u64)->u64{{var a:=x;var j:=0;'
            f'while j<2000000{{a=((a{op}{d}u64)^(a>>13u64))+cast<u64>(j);j+=1}}ret a}}')

def c_source(op,d):
    return ('#include <stdint.h>\n'
            'uint64_t main_kernel(uint64_t x){uint64_t a=x;'
            'for(uint32_t j=0;j<2000000;j++)'
            f'{{a=((a{op}UINT64_C({d}))^(a>>13))+((uint64_t)j);}}return a;}}\n')

def map_kru(blob):
    offset=0x209+struct.unpack_from('<i',blob,0x205)[0]
    mem=mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    mem.write(blob)
    fun=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+offset)
    return mem,fun

def bench_one(fn,seed):
    return fn(seed)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    group=parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--baseline-zip',type=Path)
    group.add_argument('--baseline-elf',type=Path)
    parser.add_argument('--output',type=Path,default=ROOT/'build/magic-quotient-benchmark.json')
    args=parser.parse_args()
    subprocess.run([ROOT/'kru','native-bootstrap'],check=True,capture_output=True)
    with tempfile.TemporaryDirectory(prefix='kru-r63-bench-') as td:
        t=Path(td)
        if args.baseline_zip:
            with zipfile.ZipFile(args.baseline_zip) as z:
                raw=bytes.fromhex(z.read('Kru/compiler/machine/machine37.elf.hex').decode())
        else:
            raw=args.baseline_elf.read_bytes()
        old=t/'old.elf';old.write_bytes(raw);old.chmod(0o755)
        reports=[]
        for name,(op,d) in CASES.items():
            (t/'code.kru').write_text(source(op,d))
            subprocess.run([ROOT/'kru','typed-machine',t/'code.kru',t/'code.kmach'],check=True,capture_output=True)
            wire=(t/'code.kmach').read_bytes()
            images={label:subprocess.run([stage],input=wire,capture_output=True,check=True).stdout
                    for label,stage in [('R62',old),('R63',NEW)]}
            owner=[]
            funcs={}
            for label,blob in images.items():
                m,f=map_kru(blob);owner.append(m);funcs[label]=f
            (t/'code.c').write_text(c_source(op,d))
            for compiler in ['gcc','clang']:
                executable=shutil.which(compiler)
                if not executable: continue
                so=t/(compiler+'-'+name+'.so')
                subprocess.run([executable,'-O2','-fPIC','-shared','-o',so,t/'code.c'],check=True,capture_output=True)
                dll=C.CDLL(str(so))
                fn=dll.main_kernel;fn.argtypes=[C.c_uint64];fn.restype=C.c_uint64
                funcs[compiler]=fn;owner.append(dll)
            samples={key:[] for key in funcs}
            for seed in (0,1,51,MASK,MASK//2):
                expected=funcs['R62'](seed)
                for label,fn in funcs.items():
                    assert fn(seed)==expected,(name,label,seed,fn(seed),expected)
            # Warming order interleaved, then nine rotating trials.
            for fn in funcs.values():
                for _ in range(2):fn(51)
            names=list(funcs)
            for trial in range(9):
                order=names[trial%len(names):]+names[:trial%len(names)]
                for label in order:
                    now=time.perf_counter_ns();funcs[label](51)
                    samples[label].append((time.perf_counter_ns()-now)/1e6)
            medians={label:statistics.median(values) for label,values in samples.items()}
            report={'workload':name,'medians_ms':medians,'speedup_R62_to_R63':medians['R62']/medians['R63'],
                    'samples_ms':samples,'kru_elf_bytes':{k:len(v) for k,v in images.items()}}
            reports.append(report)
            print(name,' | '.join(f'{k}: {v:.3f}ms' for k,v in medians.items()),
                  f" | R62/R63: {report['speedup_R62_to_R63']:.2f}x",flush=True)
            # Make sure mapped function pointer is released before unmapping.
            del funcs,owner
        args.output.parent.mkdir(parents=True,exist_ok=True)
        args.output.write_text(json.dumps(reports,indent=2))
        print('Raw trials:',args.output)

if __name__=='__main__':main()

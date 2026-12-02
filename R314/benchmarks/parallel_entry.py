#!/usr/bin/env python3
"""Developer-only paired timing of R64 versus R65 generated native leaf calls.

Normal Kru compilation does not depend on GCC, Python, or this benchmark.
"""
from pathlib import Path
import ctypes as C
import mmap,struct,subprocess,statistics,json,random,tempfile,sys
ROOT=Path(__file__).resolve().parents[1]
OLD=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else None
NEW=ROOT/'build/bootstrap/kru-machine37.elf'
if not OLD:
    raise SystemExit('Usage: python3 benchmarks/parallel_entry.py /path/to/R64-machine37.elf')
C_CODE=r'''
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <time.h>
typedef uint64_t (*fn6)(uint64_t,uint64_t,uint64_t,uint64_t,uint64_t,uint64_t);
uint64_t run(void *ptr, unsigned rounds, uint64_t *checksum) {
    fn6 f=(fn6)ptr;
    struct timespec a,b;
    uint64_t sum=0;
    clock_gettime(CLOCK_MONOTONIC_RAW,&a);
    for(unsigned i=0;i<rounds;i++) sum+=f(i, 9,17,33,65,129);
    clock_gettime(CLOCK_MONOTONIC_RAW,&b);
    *checksum=sum;
    return (uint64_t)(b.tv_sec-a.tv_sec)*1000000000ull+(uint64_t)(b.tv_nsec-a.tv_nsec);
}
'''
RNG=random.Random(650065)
with tempfile.TemporaryDirectory(prefix='kru-r65-bench-') as wd0:
    wd=Path(wd0)
    (wd/'driver.c').write_text(C_CODE)
    subprocess.run(['cc','-O2','-fPIC','-shared','-o',str(wd/'driver.so'),str(wd/'driver.c')],check=True)
    host=C.CDLL(str(wd/'driver.so'))
    host.run.argtypes=[C.c_void_p,C.c_uint32,C.POINTER(C.c_uint64)]
    host.run.restype=C.c_uint64
    cases={
      'six_arg_5live_all_high':'a1*5u64+a2*7u64+a3*11u64+a4*13u64+a5*17u64',
      'six_arg_5live_cycle':'a0*3u64+a1*5u64+a2*7u64+a4*13u64+a5*17u64',
      'six_arg_6live_fallback':'a0*3u64+a1*5u64+a2*7u64+a3*11u64+a4*13u64+a5*17u64',
    }
    result={}
    for label,expr in cases.items():
        source=f'fn leaf(a0:u64,a1:u64,a2:u64,a3:u64,a4:u64,a5:u64)->u64{{ret {expr}}}\npub fn main()->i32{{ret 0}}\n'
        (wd/'p.kru').write_text(source)
        subprocess.run([ROOT/'kru','typed-machine',wd/'p.kru',wd/'p.mach'],check=True,capture_output=True)
        regions=[]; addresses=[]; image_lengths=[]; first_bytes=[]
        for machine in (OLD,NEW):
            p=subprocess.run([machine],input=(wd/'p.mach').read_bytes(),capture_output=True,check=True)
            img=p.stdout
            main_entry=0x209+struct.unpack_from('<i',img,0x205)[0]
            fn_entry=img.index(b'\xc3',main_entry)+1
            reg=mmap.mmap(-1,len(img),prot=7); reg.write(img)
            addresses.append(C.addressof(C.c_char.from_buffer(reg))+fn_entry)
            regions.append(reg)
            image_lengths.append(len(img))
            first_bytes.append(hex(img[fn_entry]))
        samples=[[],[]]
        for _ in range(3):
            for idx in (0,1):
                chk=C.c_uint64()
                host.run(addresses[idx],300000,C.byref(chk))
        for trial in range(17):
            order=[0,1]; RNG.shuffle(order)
            for idx in order:
                chk=C.c_uint64()
                ns=host.run(addresses[idx],3000000,C.byref(chk))
                samples[idx].append(ns/1000000)
        a,b=map(statistics.median,samples)
        result[label]={'r64_ms':a,'r65_ms':b,'speedup':a/b,'r64_samples_ms':samples[0], 'r65_samples_ms':samples[1], 'first_bytes':first_bytes,'image_sizes':image_lengths}
        print(label, f'R64 {a:.4f} ms R65 {b:.4f} ms speedup {a/b:.3f}x',flush=True)
        regions.clear()
    (ROOT/'build/r65-parallel-entry-benchmark.json').write_text(json.dumps(result,indent=2)+'\n')

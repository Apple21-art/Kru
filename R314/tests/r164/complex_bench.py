#!/usr/bin/env python3
"""Optional serial native-pair-ABI fixture; compilation excluded from timings.

Same assembly loop and call ABI for native compiled Kru and development C11
complex/libm reference. This is a scalar call benchmark, not whole applications.
"""
import argparse, ctypes as C, json, statistics, subprocess, tempfile, time
from pathlib import Path
from complex_support import *
REFERENCE=r'''
#include <complex.h>
#include <math.h>
#include <stdint.h>
#include <string.h>
typedef struct { uint64_t re,im; } Pair;
static double val(uint64_t x){ double d;memcpy(&d,&x,8);return d; }
static uint64_t bits(double x){ uint64_t u;memcpy(&u,&x,8);return u; }
Pair ref_mul(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 double complex a=CMPLX(val(ar),val(ai)),b=CMPLX(val(br),val(bi)),z=a*b;
 return (Pair){bits(creal(z)),bits(cimag(z))};
}
Pair ref_div(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 double complex a=CMPLX(val(ar),val(ai)),b=CMPLX(val(br),val(bi)),z=a/b;
 return (Pair){bits(creal(z)),bits(cimag(z))};
}
uint64_t ref_norm(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 (void)br;(void)bi;return bits(hypot(val(ar),val(ai)));
}
'''
def main():
 p=argparse.ArgumentParser();p.add_argument('--iterations',type=int,default=10000);p.add_argument('--repeats',type=int,default=7);p.add_argument('--output',type=Path,default=ROOT/'docs/evidence/r164/complex/benchmark.json');args=p.parse_args()
 assert args.iterations>0 and args.repeats>0
 results={"method":"serial paired rotations, identical assembly loop/function-pointer call and pair-register ABI; compilation excluded; no process startups inside timed region","iterations":args.iterations,"repeats":args.repeats,"reference":"C11 complex / libm hypot, cc -O3 -march=native -fno-fast-math -ffp-contract=off","operations":{}}
 with tempfile.TemporaryDirectory(prefix='kru-complex-bench-') as td:
  d=Path(td);src=d/'ref.c';src.write_text(REFERENCE)
  subprocess.run(['cc','-O3','-march=native','-fno-fast-math','-ffp-contract=off','-shared','-fPIC',src,'-lm','-o',d/'ref.so'],check=True)
  results['compiler']=subprocess.run(['cc','--version'],capture_output=True,text=True,check=True).stdout.splitlines()[0]
  ref=C.CDLL(str(d/'ref.so'))
  for op in ['mul','div','norm']:
   with NativeComplex(op) as f:
    ref_addr=C.cast(getattr(ref,'ref_'+op),C.c_void_p).value
    inputs=(U*4)(*map(bits,[1.234567890123,2.345678901234,3.456789012345,-4.567890123456]));out=(U*2)()
    # Validate that entry extraction reaches the same source kernel as bridge.
    f.call(f.kernel_address,inputs,out)
    expected=f.raw(*inputs)
    assert (tuple(out)==expected if op in PAIR_OPS else out[0]==expected),(op,'kernel entry mismatch')
    timings={'kru':[],'c11':[]};checksums={}
    for address in [f.kernel_address,ref_addr]:f.bench(address,inputs,min(100,args.iterations),out)
    for repeat in range(args.repeats):
     order=[('kru',f.kernel_address),('c11',ref_addr)]
     if repeat%2:order.reverse()
     for name,address in order:
      start=time.perf_counter_ns();checksum=f.bench(address,inputs,args.iterations,out);elapsed=time.perf_counter_ns()-start
      timings[name].append(elapsed/args.iterations);checksums[name]=hex(checksum)
    med={name:statistics.median(v) for name,v in timings.items()}
    results['operations'][op]={'ns_per_call_samples':timings,'median_ns_per_call':med,'kru_over_c11':med['kru']/med['c11'],'checksums':checksums}
 args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(results,indent=2)+'\n');print(json.dumps(results))
if __name__=='__main__':main()

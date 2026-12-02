#!/usr/bin/env python3
"""Serial R165/R164/C11 scalar-call fixture; compilation excluded from timing.

Run only after other qualification workers stop. Ordinary finite inputs,
identical assembly loops and pair ABI; differing numerical contracts remain.
"""
from baseline import baseline_root

import argparse,ctypes as C,hashlib,importlib.util,json,statistics,subprocess,tempfile,time
from pathlib import Path
from complex_support import NativeComplex,U,bits,ROOT,PAIR_OPS
spec=importlib.util.spec_from_file_location('bench164',ROOT/'tests/r164/complex_bench.py');old=importlib.util.module_from_spec(spec);spec.loader.exec_module(old)
REFERENCE=old.REFERENCE

def main():
 p=argparse.ArgumentParser();p.add_argument('--iterations',type=int,default=1000000);p.add_argument('--repeats',type=int,default=7);p.add_argument('--output',type=Path,default=ROOT/'docs/evidence/r165/complex/benchmark.json');a=p.parse_args();assert a.iterations>0 and a.repeats>0
 a.output.parent.mkdir(parents=True,exist_ok=True)
 report={'method':'serial rotating R165/R164/C11, identical assembly loop and GPR pair ABI, compilation excluded','iterations':a.iterations,'repeats':a.repeats,'reference_flags':['-O3','-march=native','-fno-fast-math','-ffp-contract=off'],'inputs':[1.234567890123,2.345678901234,3.456789012345,-4.567890123456],'operations':{}}
 with tempfile.TemporaryDirectory(prefix='kru-cx165-bench-') as td:
  d=Path(td);src=d/'ref.c';src.write_text(REFERENCE);subprocess.run(['cc',*report['reference_flags'],'-shared','-fPIC',src,'-lm','-o',d/'ref.so'],check=True)
  report['compiler']=subprocess.run(['cc','--version'],capture_output=True,text=True,check=True).stdout.splitlines()[0]
  dis=subprocess.run(['objdump','-d',d/'ref.so'],capture_output=True,text=True,check=True).stdout.replace(str(d/'ref.so'),'peer-reference.so')
  (a.output.parent/'peer-disassembly.txt').write_text(dis);(a.output.parent/'peer-reference.c').write_text(REFERENCE)
  lib=C.CDLL(str(d/'ref.so'))
  for op in ['mul','div','norm']:
   with NativeComplex(op) as new,NativeComplex(op,root=baseline_root()) as baseline:
    addresses={'r165':new.kernel_address,'r164':baseline.kernel_address,'c11':C.cast(getattr(lib,'ref_'+op),C.c_void_p).value}
    inputs=(U*4)(*map(bits,report['inputs']));out=(U*2)();timings={x:[] for x in addresses};checksums={}
    for f in [new,baseline]:
     f.call(f.kernel_address,inputs,out);assert (tuple(out) if op in PAIR_OPS else out[0])==f.raw(*inputs),(op,'kernel extraction')
    for address in addresses.values():new.bench(address,inputs,min(100,a.iterations),out)
    for repeat in range(a.repeats):
     names=list(addresses);names=names[repeat%3:]+names[:repeat%3]
     if (repeat//3)%2:names.reverse()
     for name in names:
      begin=time.perf_counter_ns();checksum=new.bench(addresses[name],inputs,a.iterations,out);elapsed=time.perf_counter_ns()-begin
      timings[name].append(elapsed/a.iterations);checksums[name]=hex(checksum)
    med={x:statistics.median(v) for x,v in timings.items()}
    report['operations'][op]={'ns_per_call_samples':timings,'median_ns_per_call':med,'r164_over_r165':med['r164']/med['r165'],'r165_over_c11':med['r165']/med['c11'],'checksums':checksums,'source_image_bytes':{'r165':len(new.blob),'r164':len(baseline.blob)},'source_image_sha256':{'r165':hashlib.sha256(new.blob).hexdigest(),'r164':hashlib.sha256(baseline.blob).hexdigest()}}
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
if __name__=='__main__':main()

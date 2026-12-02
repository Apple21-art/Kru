#!/usr/bin/env python3
"""Optional BIG-to-small native conversion benchmark: preallocated buffers only.
Reports timing of native calls and NumPy/ml_dtypes casts using preallocated
views where possible. Intended for regression, not cross-machine generalizations.
"""
import ctypes as C, json, statistics as S,sys,time,platform
import numpy as np,ml_dtypes as ml
from pathlib import Path
lib=C.CDLL(str(Path(sys.argv[1]).resolve()))
rawptr=lambda arr:arr.ctypes.data_as(C.c_void_p)
formats=[('f16',np.float16,np.uint16),('bf16',ml.bfloat16,np.uint16),('e4m3fn',ml.float8_e4m3fn,np.uint8),('e5m2',ml.float8_e5m2,np.uint8)]
series=[]
for mib in [1/16,1,8,64]:
 n=int(mib*(1<<20)//4)
 # Source is preallocated and warm; deterministic wide dynamic range.
 a=np.linspace(-100,100,n,dtype=np.float32)
 for name,dtype,rawtype in formats:
  b=np.empty(n,dtype=rawtype)
  f=getattr(lib,'kru_lp49_f32_to_'+name)
  f.argtypes=[C.c_void_p,C.c_void_p,C.c_size_t];f.restype=C.c_int
  f(rawptr(a),rawptr(b),n)
  times=[];reference=[]
  for trial in range(7):
   t=time.perf_counter_ns(); assert f(rawptr(a),rawptr(b),n)==0;times.append((time.perf_counter_ns()-t)/1e6)
   t=time.perf_counter_ns(); np.copyto(b.view(dtype),a,casting='unsafe');reference.append((time.perf_counter_ns()-t)/1e6)
  row={'source_mib':mib,'op':name,'elements':n,'native_ms':S.median(times),'reference_ms':S.median(reference),'native_trials_ms':times,'ref_trials_ms':reference}
  series.append(row)
  print('%5g MiB %-7s Kru %9.3f ms reference %9.3f ms'%(mib,name,row['native_ms'],row['reference_ms']),flush=True)
Path(sys.argv[2] if len(sys.argv)>2 else 'build/r49-bench.json').write_text(json.dumps({'host':platform.uname()._asdict(),'tests':series},indent=2))

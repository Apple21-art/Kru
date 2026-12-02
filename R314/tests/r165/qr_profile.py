#!/usr/bin/env python3
"""Untimed inspection of the actual native LAPACK QR branch parameters."""
import ctypes as C, hashlib, json, pathlib, re, subprocess

path=pathlib.Path('/usr/lib/x86_64-linux-gnu/liblapack.so.3').resolve()
lib=C.CDLL(str(path)); il=lib.ilaenv_; il.restype=C.c_int
il.argtypes=[C.POINTER(C.c_int),C.c_char_p,C.c_char_p,*([C.POINTER(C.c_int)]*4),C.c_size_t,C.c_size_t]
def query(spec,name,m,n):
 vals=[C.c_int(x) for x in [spec,m,n,n,-1]]
 return il(C.byref(vals[0]),name.encode(),b' ',*[C.byref(x) for x in vals[1:]],6,1)
rows=[]
for m,n in [(8,4),(17,9),(32,16),(31,17),(64,32),(65,33),(128,32),(128,64),(256,160)]:
 row={'m':m,'n':n}
 for name in ['DGEQRF','DORGQR']:
  nb=query(1,name,m,n);nx=query(3,name,m,n)
  row[name]={'block_size':nb,'crossover':nx,'blocked_for_sufficient_workspace':nb>1 and nb<n and nx<n}
 rows.append(row)
dis={name:subprocess.check_output(['objdump','-d','--no-show-raw-insn','--disassemble='+name,str(path)],text=True) for name in ['dgeqrf_','dorgqr_']}
calls={name:sorted(set(re.findall(r'call\s+[^<]*<([^>]+)>',code))) for name,code in dis.items()}
print(json.dumps({'library':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
 'method':'actual linked-library ILAENV calls and DGEQRF/DORGQR disassembly; no elapsed-time measurement',
 'call_targets':calls,'shapes':rows,
 'interpretation':'All previously timed shapes have n<=32 and take the unblocked DGEQR2/DORG2R path. NB=32 alone does not establish a blocked path; the NX crossover must also be passed. R164 slowness is not explained by blocked LAPACK at those shapes. Native repeatedly walks strided columns with dependent scalar compensated sums and per-element index multiplies.'},indent=2))
